import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:xiaoshouji/core/theme.dart';
import 'package:xiaoshouji/data/models/mask.dart';
import 'package:xiaoshouji/providers/app_state.dart';
import 'package:xiaoshouji/providers/mask_provider.dart';
import 'package:xiaoshouji/ui/pages/settings/api_config_page.dart';
import 'package:xiaoshouji/ui/pages/settings/mask_editor_page.dart';
import 'package:xiaoshouji/ui/pages/settings/world_book_page.dart';
import 'package:xiaoshouji/ui/widgets/avatar.dart';

/// AI 控制台（聊天右上角）：用户配置、世界书、时间与记忆、翻译与交互。
class AiConsolePage extends StatefulWidget {
  final Mask mask;

  const AiConsolePage({super.key, required this.mask});

  @override
  State<AiConsolePage> createState() => _AiConsolePageState();
}

class _AiConsolePageState extends State<AiConsolePage> {
  late final TextEditingController _persona;
  late final TextEditingController _interval;
  late final TextEditingController _rounds;

  @override
  void initState() {
    super.initState();
    _persona = TextEditingController(text: widget.mask.persona);
    _interval = TextEditingController(
        text: widget.mask.replyIntervalSeconds.toString());
    _rounds = TextEditingController(
        text: widget.mask.memorySummaryRounds.toString());
  }

  @override
  void dispose() {
    _persona.dispose();
    _interval.dispose();
    _rounds.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final app = context.read<AppState>();
    final updated = widget.mask.copyWith(
      persona: _persona.text,
      replyIntervalSeconds: int.tryParse(_interval.text) ?? 2,
      memorySummaryRounds: int.tryParse(_rounds.text) ?? 20,
    );
    await app.maskRepo.upsert(updated);
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('已保存')),
      );
      Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.paper,
      appBar: AppBar(
        title: const Text('AI 控制台'),
        actions: [
          TextButton(onPressed: _save, child: const Text('保存')),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // 用户配置区
          _section('用户配置'),
          ListTile(
            leading: Avatar(
                imagePath: widget.mask.avatarPath,
                name: widget.mask.name,
                size: 44),
            title: const Text('头像 / 备注 / 人设'),
            trailing: const Icon(Icons.chevron_right, size: 18),
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => MaskEditorPage(mask: widget.mask),
              ),
            ),
          ),
          ListTile(
            title: const Text('聊天背景'),
            subtitle: const Text('从相册上传，用作此角色的聊天背景'),
            trailing: const Icon(Icons.chevron_right, size: 18),
            onTap: () => _pickBackground(),
          ),
          const SizedBox(height: 8),
          _section('对方人设 (Prompt)'),
          TextField(
            controller: _persona,
            maxLines: 6,
            decoration: const InputDecoration(
              hintText: '输入这个角色的详细人设…',
              alignLabelWithHint: true,
            ),
          ),
          const SizedBox(height: 16),
          _section('世界书'),
          ListTile(
            title: const Text('绑定世界书'),
            subtitle: const Text('弹出小方框勾选要绑定的世界书'),
            trailing: const Icon(Icons.chevron_right, size: 18),
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const WorldBookPage()),
            ),
          ),
          const SizedBox(height: 8),
          _section('时间与记忆'),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _interval,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: '回复间隔（秒）',
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: TextField(
                  controller: _rounds,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'N 轮后总结',
                  ),
                ),
              ),
            ],
          ),
          ListTile(
            title: const Text('总结模型'),
            subtitle: Text(widget.mask.summaryModel ?? '跟随当前渠道模型'),
            trailing: const Icon(Icons.chevron_right, size: 18),
            onTap: () => _pickSummaryModel(),
          ),
          const SizedBox(height: 8),
          _section('翻译与交互'),
          SwitchListTile(
            title: const Text('自动翻译粤语为普通话'),
            value: widget.mask.autoTranslate,
            onChanged: (v) async {
              await context.read<AppState>().maskRepo.upsert(
                    widget.mask.copyWith(autoTranslate: v),
                  );
              setState(() {});
            },
          ),
          SwitchListTile(
            title: const Text('AI 主动发消息'),
            value: widget.mask.proactiveMessage,
            onChanged: (v) async {
              await context.read<AppState>().maskRepo.upsert(
                    widget.mask.copyWith(proactiveMessage: v),
                  );
              setState(() {});
            },
          ),
          const SizedBox(height: 8),
          _section('API 渠道'),
          ListTile(
            title: const Text('管理 API 渠道'),
            subtitle: const Text('添加 / 编辑 API Key、Base URL、模型'),
            trailing: const Icon(Icons.chevron_right, size: 18),
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const ApiConfigPage()),
            ),
          ),
        ],
      ),
    );
  }

  Widget _section(String title) => Padding(
        padding: const EdgeInsets.only(top: 8, bottom: 6),
        child: Text(
          title,
          style: const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: AppTheme.muted,
          ),
        ),
      );

  Future<void> _pickBackground() async {
    final app = context.read<AppState>();
    final path = await app.storageService.pickAndSave('background');
    if (path != null) {
      await app.maskRepo.upsert(widget.mask.copyWith(backgroundPath: path));
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('背景已更新')),
        );
      }
    }
  }

  void _pickSummaryModel() {
    final models = ['gpt-4o-mini', 'gpt-4o', 'claude-3-5-sonnet', '自定义'];
    showDialog(
      context: context,
      builder: (ctx) => SimpleDialog(
        title: const Text('选择总结模型'),
        children: models
            .map((m) => SimpleDialogOption(
                  onPressed: () async {
                    await context.read<AppState>().maskRepo.upsert(
                          widget.mask.copyWith(summaryModel: m),
                        );
                    if (ctx.mounted) Navigator.pop(ctx);
                    setState(() {});
                  },
                  child: Text(m),
                ))
            .toList(),
      ),
    );
  }
}
