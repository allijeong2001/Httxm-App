import 'dart:async';
import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:xiaoshouji/core/constants.dart';
import 'package:xiaoshouji/core/utils/url_utils.dart';
import 'package:xiaoshouji/data/models/api_channel.dart';
import 'package:xiaoshouji/services/api_exception.dart';

/// OpenAI 标准 API 客户端。
/// 负责：URL 归一化、鉴权头、30 秒超时、错误码拦截、SSE 流式解析。
class ApiService {
  final Dio _dio;

  ApiService({Dio? dio})
      : _dio = dio ?? Dio(_buildBaseOptions()) {
    _installInterceptors();
  }

  static BaseOptions _buildBaseOptions() => BaseOptions(
        connectTimeout:
            const Duration(seconds: AppConstants.requestTimeoutSeconds),
        sendTimeout:
            const Duration(seconds: AppConstants.requestTimeoutSeconds),
        receiveTimeout:
            const Duration(seconds: AppConstants.requestTimeoutSeconds),
        responseType: ResponseType.stream,
        headers: const {
          'Content-Type': 'application/json',
          'Accept': 'text/event-stream',
        },
      );

  void _installInterceptors() {
    _dio.interceptors.add(
      InterceptorsWrapper(
        onError: (DioException e, ErrorInterceptorHandler handler) {
          // 统一把 Dio 的各种异常翻译成友好的 ApiException。
          if (e.type == DioExceptionType.connectionTimeout ||
              e.type == DioExceptionType.sendTimeout ||
              e.type == DioExceptionType.receiveTimeout) {
            return handler.reject(DioException(
              requestOptions: e.requestOptions,
              error: const ApiException(
                '请求超时（30 秒），请检查网络或更换 API 渠道。',
              ),
            ));
          }
          if (e.type == DioExceptionType.connectionError) {
            return handler.reject(DioException(
              requestOptions: e.requestOptions,
              error: const ApiException(
                '无法连接到服务器，请检查网络或 Base URL。',
              ),
            ));
          }
          final status = e.response?.statusCode;
          if (status != null) {
            return handler.reject(DioException(
              requestOptions: e.requestOptions,
              error: ApiException.fromStatus(status),
            ));
          }
          handler.reject(e);
        },
      ),
    );
  }

  /// 发起流式聊天请求，逐字返回增量文本（打字机效果）。
  ///
  /// [messages] 为 OpenAI 标准 messages 数组。
  /// [channel] 为当前启用的渠道。
  /// 通过 [cancelToken] 支持用户中途停止生成。
  Stream<String> chatStream({
    required ApiChannel channel,
    required List<Map<String, dynamic>> messages,
    String? modelOverride,
    CancelToken? cancelToken,
  }) {
    final url =
        UrlUtils.buildChatCompletionsUrl(channel.baseUrl, customPath: channel.apiPath);
    if (url.isEmpty) {
      return Stream.error(
        const ApiException('尚未配置有效的 API Base URL，请先到「API」页面添加渠道。'),
      );
    }

    final controller = StreamController<String>();
    final effectiveModel =
        (modelOverride != null && modelOverride.isNotEmpty)
            ? modelOverride
            : channel.model;

    // 用异步函数驱动 controller，捕获所有异常后转成 ApiException 推给 UI。
    _pump(
      controller: controller,
      url: url,
      channel: channel,
      messages: messages,
      model: effectiveModel,
      cancelToken: cancelToken,
    );
    return controller.stream;
  }

  Future<void> _pump({
    required StreamController<String> controller,
    required String url,
    required ApiChannel channel,
    required List<Map<String, dynamic>> messages,
    required String model,
    CancelToken? cancelToken,
  }) async {
    try {
      final response = await _dio.post<ResponseBody>(
        url,
        cancelToken: cancelToken,
        options: Options(
          headers: {
            'Authorization': 'Bearer ${channel.apiKey}',
          },
          responseType: ResponseType.stream,
        ),
        data: {
          'model': model,
          'messages': messages,
          'stream': true,
          'temperature': 0.9,
        },
      );

      final body = response.data;
      if (body == null) throw const ApiException('服务方返回了空响应。');

      // 非 2xx 的流式响应 Dio 默认不抛错，这里主动检查。
      final status = response.statusCode ?? 200;
      if (status < 200 || status >= 300) {
        throw ApiException.fromStatus(status);
      }

      await _consumeSse(body.stream, controller);
      await controller.close();
    } on ApiException catch (e) {
      if (!controller.isClosed) controller.addError(e);
      if (!controller.isClosed) await controller.close();
    } on DioException catch (e) {
      final err = e.error;
      if (err is ApiException) {
        if (!controller.isClosed) controller.addError(err);
      } else {
        if (!controller.isClosed) {
          controller.addError(ApiException.fromStatus(e.response?.statusCode));
        }
      }
      if (!controller.isClosed) await controller.close();
    } catch (e) {
      if (!controller.isClosed) {
        controller.addError(
          ApiException('解析响应时出错：${e.toString()}'),
        );
      }
      if (!controller.isClosed) await controller.close();
    }
  }

  /// 逐块消费 SSE 字节流并解析增量文本。
  /// 容错点：
  ///  - 分块可能把一行切成两半 → 用 buffer 拼接
  ///  - 中转站可能无 `data:` 前缀直接吐 JSON
  ///  - 可能缺少 `[DONE]` → 流关闭即自然收尾，不报错、不无限等待
  Future<void> _consumeSse(
    Stream<List<int>> byteStream,
    StreamController<String> controller,
  ) async {
    final buffer = StringBuffer();
    await for (final chunk in byteStream) {
      buffer.write(utf8.decode(chunk, allowMalformed: true));
      // 按换行拆行，保留最后一段不完整内容到下一轮。
      final text = buffer.toString();
      final lines = text.split('\n');
      buffer.clear();
      for (var i = 0; i < lines.length - 1; i++) {
        final done = _handleSseLine(lines[i], controller);
        if (done) return;
      }
      buffer.write(lines.last);
    }
    // 流结束：处理 buffer 里最后一行（可能无换行结尾）。
    if (buffer.isNotEmpty) {
      _handleSseLine(buffer.toString(), controller);
    }
    // 注意：即使没有 [DONE] 也正常结束，由调用方 close。
  }

  /// 处理单行 SSE，返回 true 表示遇到 [DONE] 应停止。
  bool _handleSseLine(
    String rawLine,
    StreamController<String> controller,
  ) {
    var line = rawLine.trim();
    if (line.isEmpty) return false;
    if (line.startsWith('data:')) {
      line = line.substring(5).trimLeft();
    }
    if (line == '[DONE]') return true;

    // 有些中转站返回 {"error":...} 作为一行。
    if (line.startsWith('{')) {
      try {
        final obj = jsonDecode(line) as Map<String, dynamic>;
        if (obj.containsKey('error')) {
          final msg = obj['error'] is Map
              ? (obj['error'] as Map)['message']?.toString() ?? '请求失败'
              : obj['error'].toString();
          throw ApiException('接口返回错误：$msg');
        }
        final delta = _extractDelta(obj);
        if (delta.isNotEmpty && !controller.isClosed) controller.add(delta);
      } on ApiException {
        rethrow;
      } catch (_) {
        // 忽略不规范 JSON 分块，保证打字机效果不断连。
      }
    }
    return false;
  }

  /// 从标准 / 变体结构中取出本次增量文本。
  String _extractDelta(Map<String, dynamic> obj) {
    final choices = obj['choices'];
    if (choices is! List || choices.isEmpty) return '';
    final first = choices.first;
    if (first is! Map) return '';
    // 标准 delta.content
    final delta = first['delta'];
    if (delta is Map && delta['content'] is String) {
      return delta['content'] as String;
    }
    // 非流式兼容：message.content
    final message = first['message'];
    if (message is Map && message['content'] is String) {
      return message['content'] as String;
    }
    // 少数中转站把文本直接放 text 字段
    if (first['text'] is String) return first['text'] as String;
    return '';
  }

  /// 非流式请求（用于记忆总结、翻译等不需要打字机的场景）。
  Future<String> chatOnce({
    required ApiChannel channel,
    required List<Map<String, dynamic>> messages,
    String? modelOverride,
  }) async {
    final url =
        UrlUtils.buildChatCompletionsUrl(channel.baseUrl, customPath: channel.apiPath);
    if (url.isEmpty) throw const ApiException('尚未配置有效的 API Base URL。');
    try {
      final response = await _dio.post<dynamic>(
        url,
        options: Options(
          headers: {'Authorization': 'Bearer ${channel.apiKey}'},
          responseType: ResponseType.json,
          extra: const {'stream': false},
        ),
        data: {
          'model': modelOverride ?? channel.model,
          'messages': messages,
          'stream': false,
        },
      );
      final data = response.data;
      // ResponseType.json 时 data 应是 Map；兼容被解析成字符串的情况。
      Map<String, dynamic>? obj;
      if (data is Map) {
        obj = Map<String, dynamic>.from(data);
      } else if (data is ResponseBody) {
        final bytes = await _readAll(data.stream);
        obj = jsonDecode(utf8.decode(bytes)) as Map<String, dynamic>;
      }
      if (obj == null) throw const ApiException('服务方返回格式异常。');
      final choices = obj['choices'];
      if (choices is List && choices.isNotEmpty && choices.first is Map) {
        final msg = (choices.first as Map)['message'];
        if (msg is Map && msg['content'] is String) return msg['content'];
      }
      throw const ApiException('服务方未返回有效内容。');
    } on ApiException {
      rethrow;
    } on DioException catch (e) {
      final inner = e.error;
      if (inner is ApiException) throw inner;
      throw ApiException.fromStatus(e.response?.statusCode);
    } catch (e) {
      if (e is ApiException) rethrow;
      throw ApiException('请求失败：$e');
    }
  }

  Future<List<int>> _readAll(Stream<List<int>> stream) async {
    final out = <int>[];
    await for (final chunk in stream) {
      out.addAll(chunk);
    }
    return out;
  }

  /// 测试渠道连通性：发一条极短请求，成功返回模型回复。
  Future<String> testChannel(ApiChannel channel) async {
    return chatOnce(
      channel: channel,
      messages: [
        {'role': 'user', 'content': '请只回复两个字：正常'},
      ],
    );
  }

  void dispose() {
    _dio.close(force: true);
  }
}
