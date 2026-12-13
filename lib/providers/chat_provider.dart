import 'dart:async';
import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:xiaoshouji/core/constants.dart';
import 'package:xiaoshouji/core/id_utils.dart';
import 'package:xiaoshouji/data/models/chat_message.dart';
import 'package:xiaoshouji/data/models/mask.dart';
import 'package:xiaoshouji/providers/app_state.dart';
import 'package:xiaoshouji/services/api_exception.dart';

/// 聊天状态：负责某个面具下的消息加载、发送、AI 回复、翻译、错误提示。
/// 所有数据访问都以当前 mask.id 为键，天然隔离。
class ChatProvider with ChangeNotifier {
  final AppState app;
  ChatProvider(this.app);

  List<ChatMessage> _messages = [];
  bool _loading = false;
  bool _generating = false;
  String? _error;
  String? _currentMaskId;
  CancelToken? _cancelToken;

  List<ChatMessage> get messages => _messages;
  bool get loading => _loading;
  bool get generating => _generating;
  String? get error => _error;

  /// 加载指定面具的消息。切换角色时调用，杜绝残留上一角色记录。
  Future<void> loadFor(Mask mask) async {
    _currentMaskId = mask.id;
    _loading = true;
    _error = null;
    notifyListeners();
    try {
      _messages = await app.messageRepo.getMessages(mask.id, limit: 300);
    } catch (e) {
      _error = '读取聊天记录失败：$e';
    }
    _loading = false;
    notifyListeners();
  }

  /// 用户在当前面具下发送一条消息（可为文字/图片/语音文字等）。
  Future<void> sendUserMessage({
    required Mask mask,
    required String text,
    String type = AppConstants.msgText,
    String? mediaPath,
    String? extraJson,
  }) async {
    if (text.trim().isEmpty && mediaPath == null) return;
    _error = null;
    final msg = ChatMessage(
      id: IdUtils.prefixed('msg'),
      maskId: mask.id,
      sender: AppConstants.senderUser,
      type: type,
      content: text,
      rawText: type == AppConstants.msgVoice ? text : null,
      mediaPath: mediaPath,
      extraJson: extraJson,
      createdAt: DateTime.now(),
    );
    await app.messageRepo.insert(msg);
    _messages.add(msg);
    notifyListeners();
  }

  /// 触发 AI 回复。把用户最后一条文字作为输入，生成多条气泡。
  Future<void> generateReply(Mask mask) async {
    final channel = await app.apiChannelRepo.getEnabled();
    if (channel == null) {
      _error = '请先到「API」页面添加一个可用的渠道。';
      notifyListeners();
      return;
    }
    // 取最后一条用户消息作为输入
    final lastUser = _messages.lastWhere(
      (m) => m.isUser,
      orElse: () => ChatMessage(
        id: '',
        maskId: mask.id,
        sender: AppConstants.senderUser,
        type: AppConstants.msgText,
        content: '嗨',
        createdAt: DateTime.now(),
      ),
    );
    final inputText = lastUser.rawText ?? lastUser.content;

    _generating = true;
    _error = null;
    notifyListeners();

    try {
      final replies = await app.aiService.generate(
        mask: mask,
        userText: inputText,
        channel: channel,
      );
      // 按面具间隔模拟「打字/思考」延迟
      for (final reply in replies) {
        if (_currentMaskId != mask.id) break; // 用户已切换角色，立即停止
        await Future<void>.delayed(
          Duration(seconds: mask.replyIntervalSeconds.clamp(0, 10)),
        );
        await app.messageRepo.insert(reply);
        _messages.add(reply);
        notifyListeners();
      }
    } on ApiException catch (e) {
      _error = e.userMessage;
      notifyListeners();
    } catch (e) {
      _error = '生成回复失败：$e';
      notifyListeners();
    } finally {
      _generating = false;
      notifyListeners();
    }
  }

  /// 一键发送并回复。
  Future<void> sendAndReply({
    required Mask mask,
    required String text,
    String type = AppConstants.msgText,
    String? mediaPath,
    String? extraJson,
  }) async {
    await sendUserMessage(
      mask: mask,
      text: text,
      type: type,
      mediaPath: mediaPath,
      extraJson: extraJson,
    );
    await generateReply(mask);
  }

  /// 点击翻译按钮：展开/收起普通话译文。
  Future<void> toggleTranslate(ChatMessage message, Mask mask) async {
    if (message.mandarinText != null && message.mandarinText!.isNotEmpty) {
      // 已翻译 → 清空实现「收起，只剩粤语」
      await app.messageRepo.updateMandarin(message.id, '');
      final idx = _messages.indexWhere((m) => m.id == message.id);
      if (idx != -1) {
        _messages[idx] =
            _messages[idx].copyWith(mandarinText: '');
        notifyListeners();
      }
      return;
    }
    final channel = await app.apiChannelRepo.getEnabled();
    if (channel == null) {
      _error = '翻译需要先配置 API 渠道。';
      notifyListeners();
      return;
    }
    try {
      final result = await app.translationService.translate(
        messageId: message.id,
        cantoneseText: message.content,
        channel: channel,
      );
      final idx = _messages.indexWhere((m) => m.id == message.id);
      if (idx != -1) {
        _messages[idx] = _messages[idx].copyWith(mandarinText: result);
        notifyListeners();
      }
    } on ApiException catch (e) {
      _error = e.userMessage;
      notifyListeners();
    }
  }

  /// 停止当前生成。
  void stopGenerating() {
    _cancelToken?.cancel('用户停止');
    _generating = false;
    notifyListeners();
  }

  void clearError() {
    _error = null;
    notifyListeners();
  }

  /// 解析红包/转账附加信息（金额、祝福语）。
  Map<String, dynamic> parseExtra(ChatMessage msg) {
    if (msg.extraJson == null || msg.extraJson!.isEmpty) return {};
    try {
      return jsonDecode(msg.extraJson!) as Map<String, dynamic>;
    } catch (_) {
      return {};
    }
  }
}
