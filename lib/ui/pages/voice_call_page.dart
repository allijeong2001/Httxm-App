import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:xiaoshouji/core/theme.dart';
import 'package:xiaoshouji/data/models/mask.dart';
import 'package:xiaoshouji/providers/app_state.dart';
import 'package:xiaoshouji/services/api_exception.dart';
import 'package:xiaoshouji/ui/widgets/avatar.dart';
import 'package:xiaoshouji/ui/widgets/breathing_orb.dart';

/// 全屏语音通话（ChatGPT 风格）。
/// 纯 UI 假动作：中心呼吸圆球微动；用户打字发送时圆球进入「说话中」动效，
/// 底层依然走 OpenAI 文字流式 API，把增量文字显示在圆球下方字幕。
class VoiceCallPage extends StatefulWidget {
  final Mask mask;

  const VoiceCallPage({super.key, required this.mask});

  @override
  State<VoiceCallPage> createState() => _VoiceCallPageState();
}

class _VoiceCallPageState extends State<VoiceCallPage> {
  final _controller = TextEditingController();
  final _subtitle = ValueNotifier<String>('');
  bool _speaking = false;
  bool _connected = true;

  @override
  void dispose() {
    _controller.dispose();
    _subtitle.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    final text = _controller.text.trim();
    if (text.isEmpty) return;
    _controller.clear();
    setState(() => _speaking = true);
    _subtitle.value = '';

    final app = context.read<AppState>();
    final channel = await app.apiChannelRepo.getEnabled();
    if (channel == null) {
      _subtitle.value = '请先配置 API 渠道';
      setState(() => _speaking = false);
      return;
    }

    final contextMessages = [
      {
        'role': 'system',
        'content': '${widget.mask.persona}\n你在电话里用粤语自然聊天，简短口语，'
            '每次只说一小段，像 real phone call。',
      },
      {'role': 'user', 'content': text},
    ];

    final buffer = StringBuffer();
    try {
      await for (final delta
          in app.apiService.chatStream(channel: channel, messages: contextMessages)) {
        buffer.write(delta);
        _subtitle.value = buffer.toString();
      }
    } on ApiException catch (e) {
      _subtitle.value = e.userMessage;
    } catch (e) {
      _subtitle.value = '通话出错：$e';
    } finally {
      if (mounted) setState(() => _speaking = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFFAFAFA),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        leading: IconButton(
          icon: const Icon(Icons.keyboard_arrow_down),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text('语音通话', style: TextStyle(fontSize: 15)),
      ),
      body: SafeArea(
        child: Column(
          children: [
            const SizedBox(height: 40),
            Avatar(
                imagePath: widget.mask.avatarPath,
                name: widget.mask.name,
                size: 72),
            const SizedBox(height: 12),
            Text(widget.mask.name,
                style:
                    const TextStyle(fontSize: 20, fontWeight: FontWeight.w600)),
            const SizedBox(height: 6),
            Text(_connected ? '通话中 · 00:32' : '正在连接…',
                style: const TextStyle(fontSize: 13, color: AppTheme.muted)),
            const Spacer(),
            BreathingOrb(speaking: _speaking),
            const Spacer(),
            // 字幕：流式文字
            ValueListenableBuilder<String>(
              valueListenable: _subtitle,
              builder: (_, text, __) => ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 44, maxHeight: 90),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 28),
                  child: Text(
                    text,
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontSize: 16, height: 1.4),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 16),
            // 打字输入框（底层走文字 API）
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _controller,
                      decoration: InputDecoration(
                        hintText: '说点什么（输入文字）…',
                        filled: true,
                        fillColor: Colors.white,
                        suffixIcon: IconButton(
                          icon: const Icon(Icons.send_rounded),
                          onPressed: _send,
                        ),
                      ),
                      onSubmitted: (_) => _send(),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),
            // 挂断按钮
            GestureDetector(
              onTap: () => Navigator.pop(context),
              child: Container(
                width: 64,
                height: 64,
                decoration: const BoxDecoration(
                  color: Colors.black,
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.call_end, color: Colors.white, size: 28),
              ),
            ),
            const SizedBox(height: 30),
          ],
        ),
      ),
    );
  }
}
