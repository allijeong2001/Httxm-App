import 'package:flutter/material.dart';
import 'package:xiaoshouji/core/theme.dart';

/// 微信风底部输入栏：左侧语音切换、文本框、表情、右侧 + 号。
/// [onPlusTap] 打开十字扩展面板；[onSend] 发送文本。
class InputBar extends StatelessWidget {
  final TextEditingController controller;
  final bool voiceMode;
  final VoidCallback onToggleVoice;
  final VoidCallback onPlusTap;
  final VoidCallback onSend;
  final VoidCallback onEmojiTap;

  const InputBar({
    super.key,
    required this.controller,
    required this.voiceMode,
    required this.onToggleVoice,
    required this.onPlusTap,
    required this.onSend,
    required this.onEmojiTap,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: const BoxDecoration(
        color: AppTheme.paper,
        border: Border(top: BorderSide(color: AppTheme.line)),
      ),
      child: Row(
        children: [
          IconButton(
            icon: Icon(voiceMode ? Icons.keyboard_alt_outlined : Icons.mic_none),
            onPressed: onToggleVoice,
          ),
          Expanded(
            child: Container(
              constraints: const BoxConstraints(minHeight: 38),
              decoration: BoxDecoration(
                color: const Color(0xFFF4F4F5),
                borderRadius: BorderRadius.circular(8),
              ),
              child: voiceMode
                  ? GestureDetector(
                      onTap: onSend,
                      child: const Padding(
                        padding: EdgeInsets.symmetric(vertical: 9),
                        child: Center(
                          child: Text('按住 说话 / 点击输入文字',
                              style: TextStyle(
                                  color: AppTheme.muted, fontSize: 14)),
                        ),
                      ),
                    )
                  : TextField(
                      controller: controller,
                      maxLines: 4,
                      minLines: 1,
                      decoration: const InputDecoration(
                        hintText: '',
                        border: InputBorder.none,
                        enabledBorder: InputBorder.none,
                        focusedBorder: InputBorder.none,
                        contentPadding:
                            EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                      ),
                      onSubmitted: (_) => onSend(),
                    ),
            ),
          ),
          const SizedBox(width: 4),
          IconButton(
            icon: const Icon(Icons.emoji_emotions_outlined),
            onPressed: onEmojiTap,
          ),
          if (controller.text.trim().isNotEmpty)
            FilledButton(
              onPressed: onSend,
              style: FilledButton.styleFrom(
                minimumSize: const Size(56, 36),
                padding: const EdgeInsets.symmetric(horizontal: 12),
              ),
              child: const Text('发送', style: TextStyle(fontSize: 13)),
            )
          else
            IconButton(
              icon: const Icon(Icons.add_circle_outline),
              onPressed: onPlusTap,
            ),
        ],
      ),
    );
  }
}
