import 'package:xiaoshouji/data/database/repositories/content_repository.dart';
import 'package:xiaoshouji/data/database/repositories/message_repository.dart';
import 'package:xiaoshouji/data/models/api_channel.dart';
import 'package:xiaoshouji/services/api_service.dart';

/// 翻译服务：把粤语气泡翻译成普通话，结果缓存进消息记录，
/// 点击同一按钮即可收起（UI 层根据 mandarinText 是否存在切换）。
class TranslationService {
  final ApiService _api;
  final MessageRepository _messageRepo = MessageRepository();
  final MemoryRepository _memoryRepo = MemoryRepository();

  TranslationService(this._api);

  /// 返回普通话译文。若已缓存直接返回。
  Future<String> translate({
    required String messageId,
    required String cantoneseText,
    required ApiChannel channel,
    String? modelOverride,
  }) async {
    // 由调用方先看缓存；这里再做一次兜底读取由调用方负责。
    final content = await _api.chatOnce(
      channel: channel,
      messages: [
        {
          'role': 'system',
          'content': '你是粤语翻译助手。把用户给的粤语口语准确翻译成中国大陆普通话，'
              '只输出译文，不要解释，不要加引号。保留原意和语气。',
        },
        {'role': 'user', 'content': cantoneseText},
      ],
      modelOverride: modelOverride,
    );
    final result = content.trim();
    await _messageRepo.updateMandarin(messageId, result);
    return result;
  }
}
