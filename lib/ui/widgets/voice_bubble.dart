import 'package:flutter/material.dart';
import 'package:xiaoshouji/core/theme.dart';

/// 语音条气泡（iMessage 风格）：点击播放时右边三格声波做动画，
/// 长按/再次点击查看原始文字。纯 UI 假动作，底层文字由 [rawText] 提供。
class VoiceBubble extends StatefulWidget {
  final String content; // 语音背后文字
  final bool isUser;
  final VoidCallback? onTapText;

  const VoiceBubble({
    super.key,
    required this.content,
    required this.isUser,
    this.onTapText,
  });

  @override
  State<VoiceBubble> createState() => _VoiceBubbleState();
}

class _VoiceBubbleState extends State<VoiceBubble>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;
  bool playing = false;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    )..repeat();
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  void _togglePlay() {
    setState(() => playing = !playing);
    // 伪播放：固定 2 秒后停止，不调用真实音频。
    Future.delayed(const Duration(seconds: 2), () {
      if (mounted) setState(() => playing = false);
    });
  }

  @override
  Widget build(BuildContext context) {
    final seconds = (widget.content.length / 4).clamp(1, 60).round();
    final bubbleColor =
        widget.isUser ? AppTheme.bubbleOutgoing : AppTheme.bubbleIncoming;
    final fg = widget.isUser ? Colors.white : AppTheme.ink;

    return GestureDetector(
      onTap: _togglePlay,
      onLongPress: widget.onTapText,
      child: Container(
        constraints: BoxConstraints(
          maxWidth: MediaQuery.of(context).size.width * 0.55,
        ),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
        decoration: BoxDecoration(
          color: bubbleColor,
          borderRadius: BorderRadius.circular(18),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.play_arrow_rounded, size: 18, color: fg),
            const SizedBox(width: 6),
            // 声波动画
            AnimatedBuilder(
              animation: _ctrl,
              builder: (_, __) => Row(
                children: List.generate(5, (i) {
                  final h = playing
                      ? 4.0 +
                          ((_ctrl.value * 10 + i * 2) % 10)
                      : 4.0 + (i % 3) * 2;
                  return Container(
                    width: 2.5,
                    height: h,
                    margin: const EdgeInsets.only(right: 3),
                    decoration: BoxDecoration(
                      color: fg.withOpacity(0.8),
                      borderRadius: BorderRadius.circular(2),
                    ),
                  );
                }),
              ),
            ),
            const SizedBox(width: 4),
            Text('$seconds″', style: TextStyle(color: fg, fontSize: 13)),
          ],
        ),
      ),
    );
  }
}
