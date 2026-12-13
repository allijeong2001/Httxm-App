import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:xiaoshouji/core/theme.dart';
import 'package:xiaoshouji/providers/app_state.dart';
import 'package:xiaoshouji/providers/mask_provider.dart';
import 'package:xiaoshouji/ui/pages/chat_page.dart';
import 'package:xiaoshouji/ui/pages/moments_page.dart';
import 'package:xiaoshouji/ui/pages/profile/profile_page.dart';
import 'package:xiaoshouji/ui/pages/profile/more_page.dart';
import 'package:xiaoshouji/ui/widgets/avatar.dart';

/// 应用主壳：底部四个 Tab —— 消息 / 联系人 / 朋友圈 / 其他。
/// 个人主页可从「我」入口进入（Instagram 风格）。
class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  int _index = 0;

  @override
  Widget build(BuildContext context) {
    final masks = context.watch<MaskProvider>();
    final pages = [
      const ChatListPage(),
      ContactsPage(masks: masks.masks),
      const MomentsPage(),
      const MorePage(),
    ];

    return Scaffold(
      body: pages[_index],
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _index,
        onTap: (i) => setState(() => _index = i),
        items: const [
          BottomNavigationBarItem(
              icon: Icon(Icons.chat_bubble_outline), label: '消息'),
          BottomNavigationBarItem(
              icon: Icon(Icons.people_outline), label: '联系人'),
          BottomNavigationBarItem(
              icon: Icon(Icons.photo_library_outlined), label: '朋友圈'),
          BottomNavigationBarItem(
              icon: Icon(Icons.grid_view_outlined), label: '其他'),
        ],
      ),
    );
  }
}

/// 消息列表：展示所有面具（角色）会话，点击进入聊天。
class ChatListPage extends StatelessWidget {
  const ChatListPage({super.key});

  @override
  Widget build(BuildContext context) {
    final masks = context.watch<MaskProvider>();
    return Scaffold(
      backgroundColor: AppTheme.paper,
      appBar: AppBar(
        title: const Text('小手机'),
        actions: [
          IconButton(
            icon: const Icon(Icons.person_outline),
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => const ProfilePage(),
              ),
            ),
          ),
        ],
      ),
      body: masks.loading
          ? const Center(child: CircularProgressIndicator())
          : masks.masks.isEmpty
              ? const Center(child: Text('没有面具'))
              : ListView.builder(
                  itemCount: masks.masks.length,
                  itemBuilder: (_, i) {
                    final m = masks.masks[i];
                    return ListTile(
                      leading: Avatar(
                          imagePath: m.avatarPath, name: m.name, size: 48),
                      title: Text(m.name,
                          style: const TextStyle(fontWeight: FontWeight.w500)),
                      subtitle: Text(
                        m.persona.isEmpty ? '点我开始聊天' : m.persona,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                            fontSize: 12, color: AppTheme.muted),
                      ),
                      onTap: () async {
                        await context.read<MaskProvider>().switchTo(m.id);
                        if (context.mounted) {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => const ChatPage(),
                            ),
                          );
                        }
                      },
                    );
                  },
                ),
    );
  }
}

/// 联系人页：按面具分组列出。
class ContactsPage extends StatelessWidget {
  final List<dynamic> masks;
  const ContactsPage({super.key, required this.masks});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.paper,
      appBar: AppBar(title: const Text('联系人')),
      body: ListView.builder(
        itemCount: masks.length,
        itemBuilder: (_, i) {
          final m = masks[i];
          return ListTile(
            leading: Avatar(
                imagePath: m.avatarPath, name: m.name, size: 42),
            title: Text(m.name),
            subtitle: Text('微信号：${m.wechatId}',
                style: const TextStyle(fontSize: 12, color: AppTheme.muted)),
          );
        },
      ),
    );
  }
}

