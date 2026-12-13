import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:xiaoshouji/core/theme.dart';
import 'package:xiaoshouji/ui/pages/profile/diary_page.dart';
import 'package:xiaoshouji/ui/pages/profile/sticker_page.dart';
import 'package:xiaoshouji/ui/pages/settings/mask_editor_page.dart';
import 'package:xiaoshouji/providers/app_state.dart';
import 'package:xiaoshouji/providers/mask_provider.dart';

/// 「其他」页：面具管理 / 他的表情 / 我的日记 / 他的日记。
class MorePage extends StatelessWidget {
  const MorePage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.paper,
      appBar: AppBar(title: const Text('其他')),
      body: ListView(
        children: [
          _groupTitle('角色'),
          ListTile(
            leading: const Icon(Icons.theater_comedy_outlined),
            title: const Text('面具管理'),
            trailing: const Icon(Icons.chevron_right, size: 18),
            onTap: () => _manageMasks(context),
          ),
          ListTile(
            leading: const Icon(Icons.emoji_emotions_outlined),
            title: const Text('他的表情'),
            trailing: const Icon(Icons.chevron_right, size: 18),
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const StickerPage()),
            ),
          ),
          _groupTitle('日记'),
          ListTile(
            leading: const Icon(Icons.edit_note_outlined),
            title: const Text('我的日记'),
            trailing: const Icon(Icons.chevron_right, size: 18),
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => const DiaryPage(maskId: ''),
              ),
            ),
          ),
          ListTile(
            leading: const Icon(Icons.auto_stories_outlined),
            title: const Text('他的日记'),
            subtitle: const Text('点 + 选择角色生成'),
            trailing: const Icon(Icons.chevron_right, size: 18),
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => const DiaryPage(maskId: '__all__'),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _groupTitle(String text) => Padding(
        padding: const EdgeInsets.fromLTRB(16, 18, 16, 6),
        child: Text(text,
            style: const TextStyle(
                fontSize: 12,
                color: AppTheme.muted,
                fontWeight: FontWeight.w600)),
      );

  void _manageMasks(BuildContext context) {
    final masks = context.read<MaskProvider>().masks;
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => SizedBox(
        height: MediaQuery.of(ctx).size.height * 0.7,
        child: Column(
          children: [
            ListTile(
              leading: const Icon(Icons.add),
              title: const Text('新建面具'),
              onTap: () async {
                final app = context.read<AppState>();
                // 创建后进入编辑页完善人设
                final mask = await context.read<MaskProvider>().createDefault();
                if (ctx.mounted) Navigator.pop(ctx);
                if (context.mounted) {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => MaskEditorPage(mask: mask),
                    ),
                  );
                }
              },
            ),
            const Divider(height: 1),
            Expanded(
              child: ListView.builder(
                itemCount: masks.length,
                itemBuilder: (_, i) {
                  final m = masks[i];
                  return ListTile(
                    title: Text(m.name),
                    subtitle: Text('微信号：${m.wechatId}',
                        style: const TextStyle(fontSize: 11)),
                    trailing: IconButton(
                      icon: const Icon(Icons.delete_outline, size: 18),
                      onPressed: () async {
                        await context.read<MaskProvider>().delete(m.id);
                        if (ctx.mounted) Navigator.pop(ctx);
                      },
                    ),
                    onTap: () {
                      Navigator.pop(ctx);
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => MaskEditorPage(mask: m),
                        ),
                      );
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
