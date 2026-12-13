import 'package:xiaoshouji/core/constants.dart';

/// 聊天气泡消息。每条消息都属于唯一一个 mask_id，严禁跨面具查询。
///
/// [type] 决定气泡渲染样式：
///   text / voice / image / red_packet / transfer / gift / location / sticker / system
/// [rawText] 保存原始输入或语音条背后的文字；[content] 为展示内容。
/// [mandarinText] 是粤语气泡点击翻译后的普通话（同一条气泡下方，虚线分隔）。
class ChatMessage {
  final String id;
  final String maskId;
  final String sender; // senderUser / senderAssistant
  final String type;
  final String content;
  final String? rawText; // 语音条背后的原文字
  final String? mandarinText; // 点击翻译后的普通话
  final String? mediaPath; // 图片 / 表情 / 礼物 本地路径
  final String? extraJson; // 红包金额、祝福语、位置等结构化附加信息
  final DateTime createdAt;
  final bool isStreaming; // UI 状态：打字机效果进行中（不入库）

  const ChatMessage({
    required this.id,
    required this.maskId,
    required this.sender,
    required this.type,
    required this.content,
    this.rawText,
    this.mandarinText,
    this.mediaPath,
    this.extraJson,
    required this.createdAt,
    this.isStreaming = false,
  });

  bool get isUser => sender == AppConstants.senderUser;
  bool get isVoice => type == AppConstants.msgVoice;
  bool get canTranslate =>
      sender == AppConstants.senderAssistant && type == AppConstants.msgText;

  ChatMessage copyWith({
    String? content,
    String? mandarinText,
    String? mediaPath,
    String? extraJson,
    bool? isStreaming,
  }) {
    return ChatMessage(
      id: id,
      maskId: maskId,
      sender: sender,
      type: type,
      content: content ?? this.content,
      rawText: rawText,
      mandarinText: mandarinText ?? this.mandarinText,
      mediaPath: mediaPath ?? this.mediaPath,
      extraJson: extraJson ?? this.extraJson,
      createdAt: createdAt,
      isStreaming: isStreaming ?? this.isStreaming,
    );
  }

  Map<String, dynamic> toMap() => {
        'id': id,
        'mask_id': maskId,
        'sender': sender,
        'type': type,
        'content': content,
        'raw_text': rawText,
        'mandarin_text': mandarinText,
        'media_path': mediaPath,
        'extra_json': extraJson,
        'created_at': createdAt.millisecondsSinceEpoch,
      };

  factory ChatMessage.fromMap(Map<String, dynamic> map) => ChatMessage(
        id: map['id'] as String,
        maskId: map['mask_id'] as String,
        sender: map['sender'] as String,
        type: map['type'] as String,
        content: map['content'] as String? ?? '',
        rawText: map['raw_text'] as String?,
        mandarinText: map['mandarin_text'] as String?,
        mediaPath: map['media_path'] as String?,
        extraJson: map['extra_json'] as String?,
        createdAt: DateTime.fromMillisecondsSinceEpoch(
            map['created_at'] as int? ?? 0),
      );
}
