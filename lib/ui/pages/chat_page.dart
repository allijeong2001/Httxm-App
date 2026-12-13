import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:xiaoshouji/core/constants.dart';
import 'package:xiaoshouji/core/theme.dart';
import 'package:xiaoshouji/data/models/chat_message.dart';
import 'package:xiaoshouji/data/models/mask.dart';
import 'package:xiaoshouji/providers/app_state.dart';
import 'package:xiaoshouji/providers/chat_provider.dart';
import 'package:xiaoshouji/providers/mask_provider.dart';
import 'package:xiaoshouji/ui/pages/settings/ai_console_page.dart';
import 'package:xiaoshouji/ui/pages/voice_call_page.dart';
import 'package:xiaoshouji/ui/widgets/avatar.dart';
import 'package:xiaoshouji/ui/widgets/chat_bubble.dart';
import 'package:xiaoshouji/ui/widgets/input_bar.dart';
import 'package:xiaoshouji/ui/widgets/plus_panel.dart';

/// 聊天主界面：微信布局 + iMessage 气泡。
/// 顶部导航到 AI 控制台（右上角 ...），底部输入栏与十字扩展面板。
class ChatPage extends StatefulWidget {
  const ChatPage({super.key});

  @override
  State<ChatPage> createState() => _ChatPageState();
}

class _ChatPageState extends State<ChatPage> {
  final _controller = TextEditingController();
  final _scroll = ScrollController();
  bool _voiceMode = false;
  bool _showPlus = false;
  Mask? _mask;
  late ChatProvider _chat;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _reload());
  }

  Future<void> _reload() async {
    final masks = context.read<MaskProvider>();
    final target = masks.current;
    if (target == null) return;
    setState(() => _mask = target);
    _chat = context.read<ChatProvider>();
    await _chat.loadFor(target);
    _scrollToBottom();
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scroll.hasClients) {
        _scroll.animateTo(
          _scroll.position.maxScrollExtent,
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeOut,
        );
      }
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    final maskProvider = context.watch<MaskProvider>();
    _chat = context.watch<ChatProvider>();
    final mask = maskProvider.current;

    // 切换角色后自动重载会话
    if (mask != null && mask.id != _mask?.id) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _reload());
    }

    // 错误弹窗（API 401/404/429 等）
    if (_chat.error != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _showError(_chat.error!);
        _chat.clearError();
      });
    }

    if (!app.initialized || mask == null) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    return Scaffold(
      backgroundColor: AppTheme.paper,
      appBar: AppBar(
        title: GestureDetector(
          onTap: () => _openConsole(mask),
          child: Text(mask.name),
        ),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new),
          onPressed: () => Navigator.pop(context),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.phone_outlined),
            onPressed: () => _openVoiceCall(mask),
          ),
          IconButton(
            icon: const Icon(Icons.more_horiz),
            onPressed: () => _openConsole(mask),
          ),
        ],
      ),
      body: GestureDetector(
        // 点击空白收起扩展面板
        onTap: () => setState(() => _showPlus = false),
        child: Column(
          children: [
            Expanded(child: _buildMessageList(mask)),
            InputBar(
              controller: _controller,
              voiceMode: _voiceMode,
              onToggleVoice: () =>
                  setState(() => _voiceMode = !_voiceMode),
              onPlusTap: () => setState(() => _showPlus = !_showPlus),
              onEmojiTap: () => _openStickers(mask),
              onSend: () => _send(mask),
            ),
            if (_showPlus)
              PlusPanel(
                onAction: (key) => _onPlusAction(key, mask),
                masks: maskProvider.masks
                    .map((m) => MaskItem(id: m.id, name: m.name))
                    .toList(),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildMessageList(Mask mask) {
    final messages = _chat.messages;
    final bgPath = mask.backgroundPath;
    return Stack(
      children: [
        if (bgPath != null && bgPath.isNotEmpty && File(bgPath).existsSync())
          Positioned.fill(
            child: Opacity(
              opacity: 0.12,
              child: Image.file(File(bgPath), fit: BoxFit.cover),
            ),
          ),
        ListView.builder(
          controller: _scroll,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
          itemCount: messages.length,
          itemBuilder: (_, i) {
            final m = messages[i];
            return Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: ChatBubble(
                message: m,
                charName: mask.name,
                onTranslate: () => _chat.toggleTranslate(m, mask),
              ),
            );
          },
        ),
        if (_chat.loading)
          const Center(child: CircularProgressIndicator(strokeWidth: 2)),
        if (_chat.generating)
          const Positioned(
            bottom: 8,
            left: 0,
            right: 0,
            child: Center(
              child: Text('对方正在输入…',
                  style: TextStyle(fontSize: 12, color: AppTheme.muted)),
            ),
          ),
      ],
    );
  }

  Future<void> _send(Mask mask) async {
    final text = _controller.text.trim();
    if (text.isEmpty) return;
    _controller.clear();
    setState(() => _showPlus = false);
    await _chat.sendAndReply(
      mask: mask,
      text: text,
      type: _voiceMode ? AppConstants.msgVoice : AppConstants.msgText,
    );
    _scrollToBottom();
  }

  Future<void> _onPlusAction(String key, Mask mask) async {
    final app = context.read<AppState>();
    setState(() => _showPlus = false);

    if (key.startsWith('mask:')) {
      final id = key.substring(5);
      await context.read<MaskProvider>().switchTo(id);
      return;
    }
    switch (key) {
      case 'album':
        final path = await app.storageService.pickAndSave('chat');
        if (path != null) {
          await _chat.sendAndReply(
            mask: mask,
            text: '[图片]',
            type: AppConstants.msgImage,
            mediaPath: path,
          );
          _scrollToBottom();
        }
        break;
      case 'call':
        _openVoiceCall(mask);
        break;
      case 'location':
        _askLocation(mask);
        break;
      case 'redpacket':
      case 'transfer':
        _askMoney(mask, key == 'redpacket');
        break;
      case 'gift':
        final path = await app.storageService.pickAndSave('gift');
        if (path != null) {
          await _chat.sendUserMessage(
            mask: mask,
            text: '[礼物]',
            type: AppConstants.msgGift,
            mediaPath: path,
          );
          await _chat.generateReply(mask);
          _scrollToBottom();
        }
        break;
      case 'mask':
        _openMaskSwitcher();
        break;
      case 'sticker':
        _openStickers(mask);
        break;
    }
  }

  void _askLocation(Mask mask) {
    final c = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('发送位置'),
        content: TextField(
          controller: c,
          decoration: const InputDecoration(hintText: '输入地点名称'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('取消'),
          ),
          FilledButton(
            onPressed: () {
              final place = c.text.trim();
              Navigator.pop(ctx);
              if (place.isNotEmpty) {
                _chat.sendAndReply(
                  mask: mask,
                  text: place,
                  type: AppConstants.msgLocation,
                );
                _scrollToBottom();
              }
            },
            child: const Text('发送'),
          ),
        ],
      ),
    );
  }

  void _askMoney(Mask mask, bool isRedPacket) {
    final blessing = TextEditingController(
      text: isRedPacket ? '恭喜发财，大吉大利' : '',
    );
    final amount = TextEditingController(text: '8.88');
    final password = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(isRedPacket ? '发红包' : '转账'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: blessing,
              decoration: InputDecoration(
                hintText: isRedPacket ? '红包祝福语' : '转账备注',
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: amount,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(hintText: '金额'),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: password,
              obscureText: true,
              decoration:
                  const InputDecoration(hintText: '支付密码（演示，任意 6 位）'),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('取消'),
          ),
          FilledButton(
            onPressed: () {
              if (password.text.length != 6) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('请输入 6 位密码')),
                );
                return;
              }
              Navigator.pop(ctx);
              _chat.sendAndReply(
                mask: mask,
                text: blessing.text,
                type: isRedPacket
                    ? AppConstants.msgRedPacket
                    : AppConstants.msgTransfer,
                extraJson: jsonEncode({
                  'amount': double.tryParse(amount.text) ?? 0.0,
                }),
              );
              _scrollToBottom();
            },
            child: const Text('发送'),
          ),
        ],
      ),
    );
  }

  void _openConsole(Mask mask) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => AiConsolePage(mask: mask)),
    );
  }

  void _openVoiceCall(Mask mask) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => VoiceCallPage(mask: mask)),
    );
  }

  void _openStickers(Mask mask) async {
    final app = context.read<AppState>();
    final stickers = await app.stickerRepo.getAll();
    if (!mounted) return;
    showModalBottomSheet(
      context: context,
      builder: (ctx) => SizedBox(
        height: 240,
        child: stickers.isEmpty
            ? const Center(child: Text('还没有表情包，去「其他-他的表情」添加'))
            : GridView.builder(
                padding: const EdgeInsets.all(12),
                gridDelegate:
                    const SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: 4),
                itemCount: stickers.length,
                itemBuilder: (_, i) {
                  final s = stickers[i];
                  return GestureDetector(
                    onTap: () async {
                      Navigator.pop(ctx);
                      if (s.localPath != null) {
                        await _chat.sendUserMessage(
                          mask: mask,
                          text: '[表情]',
                          type: AppConstants.msgSticker,
                          mediaPath: s.localPath,
                        );
                        await _chat.generateReply(mask);
                        _scrollToBottom();
                      }
                    },
                    child: s.localPath != null &&
                            File(s.localPath!).existsSync()
                        ? Image.file(File(s.localPath!))
                        : const Icon(Icons.emoji_emotions_outlined, size: 40),
                  );
                },
              ),
      ),
    );
  }

  void _openMaskSwitcher() {
    final masks = context.read<MaskProvider>().masks;
    showModalBottomSheet(
      context: context,
      builder: (ctx) => ListView.builder(
        itemCount: masks.length,
        itemBuilder: (_, i) {
          final m = masks[i];
          return ListTile(
            leading: Avatar(imagePath: m.avatarPath, name: m.name, size: 38),
            title: Text(m.name),
            onTap: () {
              Navigator.pop(ctx);
              context.read<MaskProvider>().switchTo(m.id);
            },
          );
        },
      ),
    );
  }

  void _showError(String message) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('提示'),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('知道了'),
          ),
        ],
      ),
    );
  }
}
