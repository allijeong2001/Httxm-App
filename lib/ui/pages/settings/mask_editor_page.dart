import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:xiaoshouji/core/theme.dart';
import 'package:xiaoshouji/data/models/mask.dart';
import 'package:xiaoshouji/providers/app_state.dart';
import 'package:xiaoshouji/providers/mask_provider.dart';
import 'package:xiaoshouji/ui/widgets/avatar.dart';

/// 面具设置页：可上传头像作为「微信聊天头像」，id / 性格 / 口癖等人设随时修改。
class MaskEditorPage extends StatefulWidget {
  final Mask mask;

  const MaskEditorPage({super.key, required this.mask});

  @override
  State<MaskEditorPage> createState() => _MaskEditorPageState();
}

class _MaskEditorPageState extends State<MaskEditorPage> {
  late final TextEditingController _name;
  late final TextEditingController _wechatId;
  late final TextEditingController _personality;
  late final TextEditingController _habit;
  late final TextEditingController _persona;
  late Mask _mask;

  @override
  void initState() {
    super.initState();
    _mask = widget.mask;
    _name = TextEditingController(text: _mask.name);
    _wechatId = TextEditingController(text: _mask.wechatId);
    _personality = TextEditingController(text: _mask.personality);
    _habit = TextEditingController(text: _mask.speakingHabit);
    _persona = TextEditingController(text: _mask.persona);
  }

  @override
  void dispose() {
    _name.dispose();
    _wechatId.dispose();
    _personality.dispose();
    _habit.dispose();
    _persona.dispose();
    super.dispose();
  }

  Future<void> _pickAvatar() async {
    final app = context.read<AppState>();
    final path = await app.storageService.pickAndSave('avatar');
    if (path != null) {
      setState(() {
        _mask = _mask.copyWith(avatarPath: path);
      });
    }
  }

  Future<void> _save() async {
    final app = context.read<AppState>();
    final updated = _mask.copyWith(
      name: _name.text.trim().isEmpty ? _mask.name : _name.text.trim(),
      wechatId: _wechatId.text.trim(),
      personality: _personality.text.trim(),
      speakingHabit: _habit.text.trim(),
      persona: _persona.text,
    );
    await app.maskRepo.upsert(updated);
    await context.read<MaskProvider>().load();
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.paper,
      appBar: AppBar(
        title: const Text('面具设置'),
        actions: [TextButton(onPressed: _save, child: const Text('保存'))],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Center(
            child: GestureDetector(
              onTap: _pickAvatar,
              child: Stack(
                children: [
                  Avatar(
                      imagePath: _mask.avatarPath,
                      name: _mask.name,
                      size: 88),
                  Positioned(
                    right: 0,
                    bottom: 0,
                    child: Container(
                      padding: const EdgeInsets.all(4),
                      decoration: const BoxDecoration(
                        color: AppTheme.ink,
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(Icons.camera_alt,
                          size: 14, color: Colors.white),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 8),
          const Center(
            child: Text('点击头像从相册上传',
                style: TextStyle(fontSize: 12, color: AppTheme.muted)),
          ),
          const SizedBox(height: 24),
          TextField(
            controller: _name,
            decoration: const InputDecoration(labelText: '备注 / 名字'),
          ),
          const SizedBox(height: 14),
          TextField(
            controller: _wechatId,
            decoration: const InputDecoration(labelText: '微信号（ID）'),
          ),
          const SizedBox(height: 14),
          TextField(
            controller: _personality,
            decoration: const InputDecoration(labelText: '性格'),
          ),
          const SizedBox(height: 14),
          TextField(
            controller: _habit,
            decoration: const InputDecoration(labelText: '口癖'),
          ),
          const SizedBox(height: 14),
          TextField(
            controller: _persona,
            maxLines: 8,
            decoration: const InputDecoration(
              labelText: '人设 Prompt',
              alignLabelWithHint: true,
            ),
          ),
        ],
      ),
    );
  }
}
