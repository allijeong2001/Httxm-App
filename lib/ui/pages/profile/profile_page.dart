import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:xiaoshouji/core/theme.dart';
import 'package:xiaoshouji/providers/app_state.dart';
import 'package:xiaoshouji/ui/pages/settings/api_config_page.dart';
import 'package:xiaoshouji/ui/pages/settings/world_book_page.dart';
import 'package:xiaoshouji/ui/widgets/avatar.dart';

/// 魔改版 Instagram 个人主页：
/// 顶部头像 + Name + 个签；操作区「世界书」「API」两个灰色圆角按钮。
class ProfilePage extends StatefulWidget {
  const ProfilePage({super.key});

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  final _name = TextEditingController();
  final _bio = TextEditingController();
  String? _avatarPath;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      _name.text = prefs.getString('profile_name') ?? '我';
      _bio.text = prefs.getString('profile_bio') ?? '这个小手机里住着很多人。';
      _avatarPath = prefs.getString('profile_avatar');
    });
  }

  @override
  void dispose() {
    _name.dispose();
    _bio.dispose();
    super.dispose();
  }

  Future<void> _saveProfile() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('profile_name', _name.text);
    await prefs.setString('profile_bio', _bio.text);
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('资料已保存')),
      );
    }
  }

  Future<void> _pickAvatar() async {
    final path = await context.read<AppState>().storageService.pickAndSave('avatar');
    if (path != null) {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('profile_avatar', path);
      setState(() => _avatarPath = path);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.paper,
      appBar: AppBar(
        title: const Text('我的主页'),
        actions: [
          TextButton(onPressed: _saveProfile, child: const Text('保存')),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
        children: [
          Center(
            child: GestureDetector(
              onTap: _pickAvatar,
              child: Avatar(
                  imagePath: _avatarPath, name: _name.text, size: 92),
            ),
          ),
          const SizedBox(height: 4),
          const Center(
            child: Text('点击头像更换（从相册）',
                style: TextStyle(fontSize: 11, color: AppTheme.muted)),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _name,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w600),
            decoration: const InputDecoration(
              border: InputBorder.none,
              enabledBorder: InputBorder.none,
              focusedBorder: InputBorder.none,
            ),
          ),
          TextField(
            controller: _bio,
            textAlign: TextAlign.center,
            maxLines: 2,
            style: const TextStyle(fontSize: 13, color: AppTheme.muted),
            decoration: const InputDecoration(
              border: InputBorder.none,
              enabledBorder: InputBorder.none,
              focusedBorder: InputBorder.none,
            ),
          ),
          const SizedBox(height: 28),
          // 操作区：世界书 / API 两个灰色圆角按钮
          Row(
            children: [
              Expanded(
                child: _grayButton(
                  icon: Icons.menu_book_outlined,
                  label: '世界书',
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const WorldBookPage(),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _grayButton(
                  icon: Icons.api_outlined,
                  label: 'API',
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const ApiConfigPage(),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _grayButton({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
  }) =>
      GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 18),
          decoration: BoxDecoration(
            color: AppTheme.line,
            borderRadius: BorderRadius.circular(14),
          ),
          child: Column(
            children: [
              Icon(icon, size: 24),
              const SizedBox(height: 6),
              Text(label, style: const TextStyle(fontSize: 13)),
            ],
          ),
        ),
      );
}
