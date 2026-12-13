import 'dart:io';

import 'package:flutter/material.dart';
import 'package:xiaoshouji/core/constants.dart';
import 'package:xiaoshouji/core/theme.dart';
import 'package:xiaoshouji/data/models/chat_message.dart';
import 'package:xiaoshouji/ui/widgets/money_bubble.dart';
import 'package:xiaoshouji/ui/widgets/voice_bubble.dart';

/// iMessage 风格消息气泡：
///  - 出现时带弹性缩放动画（模拟 iMessage 气泡弹出）
///  - 粤语气泡右下角有「译」小按钮，点一下在同一条下方虚线分隔显示普通话，
///    再点收起，只剩粤语
///  - 根据类型渲染 text / voice / image / sticker / gift / location / 红包转账
class ChatBubble extends StatefulWidget {
  final ChatMessage message;
  final String charName;
  final VoidCallback? onTranslate;

  const ChatBubble({
    super.key,
    required this.message,
    required this.charName,
    this.onTranslate,
  });

  @override
  State<ChatBubble> createState() => _ChatBubbleState();
}

class _ChatBubbleState extends State<ChatBubble>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;
  late final Animation<double> _scale;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 320),
    );
    _scale = CurvedAnimation(parent: _ctrl, curve: Curves.elasticOut);
    _ctrl.forward();
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final m = widget.message;
    final isUser = m.isUser;

    Widget bubble;
    switch (m.type) {
      case AppConstants.msgVoice:
        bubble = VoiceBubble(
          content: m.content,
          isUser: isUser,
          onTapText: () => _showRawText(context, m.content),
        );
        break;
      case AppConstants.msgImage:
      case AppConstants.msgSticker:
      case AppConstants.msgGift:
        bubble = _mediaBubble(m);
        break;
      case AppConstants.msgRedPacket:
      case AppConstants.msgTransfer:
        bubble = MoneyBubble(message: m, isUser: isUser);
        break;
      case AppConstants.msgLocation:
        bubble = _locationBubble(m);
        break;
      default:
        bubble = _textBubble(m, isUser);
    }

    return ScaleTransition(
      scale: _scale,
      alignment: isUser ? Alignment.centerRight : Alignment.centerLeft,
      child: Row(
        mainAxisAlignment:
            isUser ? MainAxisAlignment.end : MainAxisAlignment.start,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (isUser) _timeLabel(m),
          const SizedBox(width: 6),
          bubble,
        ],
      ),
    );
  }

  Widget _textBubble(ChatMessage m, bool isUser) {
    final bg =
        isUser ? AppTheme.bubbleOutgoing : AppTheme.bubbleIncoming;
    final fg = isUser ? Colors.white : AppTheme.ink;
    final hasTranslation =
        m.mandarinText != null && m.mandarinText!.isNotEmpty;

    return ConstrainedBox(
      constraints: BoxConstraints(
        maxWidth: MediaQuery.of(context).size.width * 0.62,
      ),
      child: Column(
        crossAxisAlignment:
            isUser ? CrossAxisAlignment.end : CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: bg,
              borderRadius: BorderRadius.only(
                topLeft: const Radius.circular(18),
                topRight: const Radius.circular(18),
                bottomLeft: Radius.circular(isUser ? 18 : 4),
                bottomRight: Radius.circular(isUser ? 4 : 18),
              ),
            ),
            child: Text(
              m.content,
              style: TextStyle(fontSize: 15.5, color: fg, height: 1.4),
            ),
          ),
          // 译按钮：仅助手的粤语文字气泡显示
          if (m.canTranslate)
            Padding(
              padding: const EdgeInsets.only(top: 4, right: 2),
              child: GestureDetector(
                onTap: widget.onTranslate,
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                  decoration: BoxDecoration(
                    border: Border.all(color: AppTheme.line),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    hasTranslation ? '收起译' : '译',
                    style: const TextStyle(
                        fontSize: 11, color: AppTheme.muted),
                  ),
                ),
              ),
            ),
          // 普通话译文：同一条气泡下方，虚线分隔
          if (hasTranslation)
            Container(
              margin: const EdgeInsets.only(top: 6),
              padding: const EdgeInsets.only(top: 6),
              width: MediaQuery.of(context).size.width * 0.58,
              decoration: const BoxDecoration(
                border: Border(
                  top: BorderSide(color: AppTheme.line, style: BorderStyle.solid),
                ),
              ),
              child: Text(
                m.mandarinText!,
                style: const TextStyle(
                  fontSize: 13.5,
                  color: AppTheme.muted,
                  height: 1.4,
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _mediaBubble(ChatMessage m) {
    final path = m.mediaPath;
    if (path != null && path.isNotEmpty && File(path).existsSync()) {
      return ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: Image.file(
          File(path),
          width: 160,
          height: m.type == AppConstants.msgSticker ? 140 : 180,
          fit: BoxFit.cover,
        ),
      );
    }
    // 无图时用极简占位（如 AI 返回的表情描述 / 礼物名）
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 22),
      decoration: BoxDecoration(
        color: AppTheme.bubbleIncoming,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        children: [
          Icon(
            m.type == AppConstants.msgGift
                ? Icons.redeem_rounded
                : Icons.emoji_emotions_outlined,
            size: 40,
            color: AppTheme.ink,
          ),
          const SizedBox(height: 6),
          Text(m.content,
              style: const TextStyle(fontSize: 13, color: AppTheme.muted)),
        ],
      ),
    );
  }

  Widget _locationBubble(ChatMessage m) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: AppTheme.bubbleIncoming,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.location_on_outlined, size: 20),
          const SizedBox(width: 6),
          Text(m.content, style: const TextStyle(fontSize: 14)),
        ],
      ),
    );
  }

  Widget _timeLabel(ChatMessage m) {
    return Text(
      '${m.createdAt.hour.toString().padLeft(2, '0')}:'
      '${m.createdAt.minute.toString().padLeft(2, '0')}',
      style: const TextStyle(fontSize: 10, color: AppTheme.muted),
    );
  }

  void _showRawText(BuildContext context, String text) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('语音内容'),
        content: Text(text),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('关闭'),
          ),
        ],
      ),
    );
  }
}
