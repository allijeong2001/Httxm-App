import 'package:flutter/material.dart';

/// 全屏语音通话的呼吸圆球。
/// 待机时缓慢呼吸；用户发文字后进入「说话中」动效（放大+光晕），纯 UI 无真实音频。
class BreathingOrb extends StatefulWidget {
  final bool speaking;

  const BreathingOrb({super.key, required this.speaking});

  @override
  State<BreathingOrb> createState() => _BreathingOrbState();
}

class _BreathingOrbState extends State<BreathingOrb>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 3),
    )..repeat(reverse: true);
  }

  @override
  void didUpdateWidget(covariant BreathingOrb oldWidget) {
    super.didUpdateWidget(oldWidget);
    _ctrl.duration = widget.speaking
        ? const Duration(milliseconds: 700)
        : const Duration(seconds: 3);
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _ctrl,
      builder: (_, __) {
        final t = _ctrl.value;
        final size = 120.0 + (widget.speaking ? t * 28 : t * 10);
        return Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: Colors.black.withOpacity(0.85),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(widget.speaking ? 0.25 : 0.12),
                blurRadius: 30 + t * 30,
                spreadRadius: 6 + t * 10,
              ),
            ],
          ),
          child: Icon(
            Icons.graphic_eq_rounded,
            color: Colors.white.withOpacity(0.9),
            size: 46,
          ),
        );
      },
    );
  }
}
