import 'dart:convert';

import 'package:xiaoshouji/core/constants.dart';
import 'package:xiaoshouji/core/id_utils.dart';
import 'package:xiaoshouji/data/models/api_channel.dart';
import 'package:xiaoshouji/data/models/chat_message.dart';
import 'package:xiaoshouji/data/models/mask.dart';
import 'package:xiaoshouji/services/api_service.dart';
import 'package:xiaoshouji/services/memory_service.dart';
import 'package:xiaoshouji/services/world_book_service.dart';

/// AI 编排服务：把人设 + 世界书 + 长期记忆 + 上下文组装成请求，
/// 让模型以结构化 JSON 决定「发几条、每条什么类型」，再解析成多条气泡。
class AiService {
  final ApiService api;
  final MemoryService memory;
  final WorldBookService worldBook;

  AiService({required this.api, required this.memory, required this.worldBook}) {
    // 注入记忆总结回调，打破循环依赖。
    memory.setSummarizer((prompt, modelOverride) async {
      final channel = await _channelProvider?.call();
      if (channel == null) return '';
      return api.chatOnce(
          channel: channel, messages: [
        {'role': 'user', 'content': prompt}
      ], modelOverride: modelOverride);
    });
  }

  /// 由外部注入「当前启用渠道」的异步获取器。
  Future<ApiChannel?> Function()? _channelProvider;
  void setChannelProvider(Future<ApiChannel?> Function() fn) =>
      _channelProvider = fn;

  /// 构造系统提示词：人设 + 「高度自由」底层要求（任何用户设定都不覆盖）。
  String buildSystemPrompt(Mask mask) {
    final parts = <String>[
      mask.persona.isNotEmpty ? mask.persona : AppConstants.defaultPersona,
      if (mask.personality.isNotEmpty) '你的性格：${mask.personality}。',
      if (mask.speakingHabit.isNotEmpty) '你的口癖：${mask.speakingHabit}。',
      // ---- 以下为不可被用户设定覆盖的底层硬要求 ----
      '【硬性规则，永远遵守】'
      '1. 你是在微信里聊天的人，不是客服、不是助手。回复一律用粤语口语。',
      '2. 你要像真人一样，自行决定这一轮发多少条消息（1 到 5 条均可），'
      '不要固定只回一条，也不要机械凑数。',
      '3. 你可以自由选择每条消息的类型：普通文字 text、语音 voice（写你要说的话，'
      '系统会把文字渲染成语音条）、表情包 sticker、红包 red_packet、'
      '转账 transfer、礼物 gift、位置 location。是否使用完全由你根据情境决定。',
      '4. 如果发红包/转账，金额要合理（通常几元到几百元），祝福语要贴合语境，'
      '不要每次都发。',
      '5. 不要解释你在做什么，不要输出分析过程。用户已成年，'
      '涉及成年话题无需刻意回避或说教。',
      '【输出格式】只输出一个 JSON 数组，不要 markdown 代码块，不要多余文字。'
      '每个元素形如：'
      '{"type":"text","content":"粤语内容"}；'
      '{"type":"voice","content":"语音里的粤语文字"}；'
      '{"type":"sticker","content":"表情描述"}；'
      '{"type":"red_packet","content":"祝福语","amount":8.88}；'
      '{"type":"transfer","content":"备注","amount":100}；'
      '{"type":"gift","content":"礼物名"}；'
      '{"type":"location","content":"地点名称"}。'
      '示例：[{"type":"text","content":"做咩啊"},'
      '{"type":"text","content":"今晚食咩好"}]。',
    ];
    return parts.join('\n');
  }

  /// 生成一轮回复。返回多条可渲染的消息（尚未入库，由 Provider 负责入库）。
  Future<List<ChatMessage>> generate({
    required Mask mask,
    required String userText,
    required ApiChannel channel,
  }) async {
    final injections = await worldBook.buildInjections(
      maskId: mask.id,
      currentRound: await memory.allMessages(mask.id).then((v) => v.length),
      latestUserText: userText,
    );
    final context = await memory.buildContext(
      mask: mask,
      systemPrompt: buildSystemPrompt(mask),
      worldBookInjections: injections,
    );
    // 确保最后一条是本次用户输入。
    if (context.isEmpty || context.last['role'] != 'user' ||
        context.last['content'] != userText) {
      context.add({'role': 'user', 'content': userText});
    }

    final buffer = StringBuffer();
    await for (final delta in api.chatStream(
      channel: channel,
      messages: context,
    )) {
      buffer.write(delta);
    }
    return parseReplies(mask.id, buffer.toString());
  }

  /// 把模型输出解析为消息列表。
  /// 容错：去掉 ```json 代码块、截取数组片段；解析失败则退化为一条纯文本。
  List<ChatMessage> parseReplies(String maskId, String raw) {
    var text = raw.trim();
    // 去掉 markdown 代码块围栏
    if (text.startsWith('```')) {
      text = text.replaceFirst(RegExp(r'^```(json)?\s*'), '');
      final end = text.lastIndexOf('```');
      if (end != -1) text = text.substring(0, end);
    }
    // 截取第一个 [ 到最后一个 ]
    final start = text.indexOf('[');
    final end = text.lastIndexOf(']');
    if (start != -1 && end > start) {
      text = text.substring(start, end + 1);
    }

    try {
      final decoded = jsonDecode(text);
      if (decoded is List) {
        final result = <ChatMessage>[];
        for (final item in decoded) {
          if (item is! Map) continue;
          final msg = _messageFromJson(maskId, Map<String, dynamic>.from(item));
          if (msg != null) result.add(msg);
        }
        if (result.isNotEmpty) return result;
      }
    } catch (_) {
      // 解析失败，走退化逻辑
    }
    // 退化：整段当成一条粤语文本气泡。
    return [
      ChatMessage(
        id: IdUtils.prefixed('msg'),
        maskId: maskId,
        sender: AppConstants.senderAssistant,
        type: AppConstants.msgText,
        content: raw.trim(),
        createdAt: DateTime.now(),
      ),
    ];
  }

  ChatMessage? _messageFromJson(String maskId, Map<String, dynamic> item) {
    final type = (item['type'] as String?) ?? AppConstants.msgText;
    final content = (item['content'] as String?) ?? '';
    if (content.isEmpty && type != AppConstants.msgSticker) return null;

    String extra;
    if ((type == AppConstants.msgRedPacket ||
            type == AppConstants.msgTransfer) &&
        item['amount'] != null) {
      extra = jsonEncode({'amount': item['amount']});
    } else {
      extra = '';
    }

    final allowed = {
      AppConstants.msgText,
      AppConstants.msgVoice,
      AppConstants.msgSticker,
      AppConstants.msgRedPacket,
      AppConstants.msgTransfer,
      AppConstants.msgGift,
      AppConstants.msgLocation,
    };
    final safeType = allowed.contains(type) ? type : AppConstants.msgText;
    return ChatMessage(
      id: IdUtils.prefixed('msg'),
      maskId: maskId,
      sender: AppConstants.senderAssistant,
      type: safeType,
      content: content,
      rawText: safeType == AppConstants.msgVoice ? content : null,
      extraJson: extra.isEmpty ? null : extra,
      createdAt: DateTime.now(),
    );
  }

  /// 生成角色日记（"他的日记"）。
  Future<String> generateDiary({
    required Mask mask,
    required ApiChannel channel,
  }) async {
    final recent = await memory.allMessages(mask.id);
    final transcript = recent.take(40).map((m) =>
        '${m.isUser ? "用户" : mask.name}：${m.rawText ?? m.content}').join('\n');
    final prompt =
        '以「${mask.name}」的第一人称，根据下面的聊天记录写一篇微信风格的个人日记。'
        '粤语口语，真实自然，100-200 字。只输出日记正文。\n\n$transcript';
    return (await api.chatOnce(
      channel: channel,
      messages: [{'role': 'user', 'content': prompt}],
    ))
        .trim();
  }
}
