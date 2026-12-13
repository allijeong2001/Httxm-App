import 'dart:io';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:xiaoshouji/core/id_utils.dart';
import 'package:xiaoshouji/core/theme.dart';
import 'package:xiaoshouji/data/models/sticker.dart';
import 'package:xiaoshouji/providers/app_state.dart';

/// 表情管理：支持从相册上传图片，或通过链接添加自定义表情包。
class StickerPage extends StatefulWidget {
  const StickerPage({super.key});

  @override
  State<StickerPage> createState() => _StickerPageState();
}

class _StickerPageState extends State<StickerPage> {
  List<Sticker> _stickers = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    _stickers = await context.read<AppState>().stickerRepo.getAll();
    setState(() => _loading = false);
  }

  Future<void> _addFromAlbum() async {
    final app = context.read<AppState>();
    final path = await app.storageService.pickAndSave('sticker');
    if (path != null) {
      await app.stickerRepo.upsert(Sticker(
        id: IdUtils.prefixed('stk'),
        name: '表情',
        localPath: path,
      ));
      _load();
    }
  }

  void _addFromUrl() {
    final url = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('通过链接添加表情'),
        content: TextField(
          controller: url,
          decoration: const InputDecoration(hintText: 'https://...'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('取消'),
          ),
          FilledButton(
            onPressed: () async {
              if (!url.text.startsWith('http')) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('请输入有效的 http(s) 链接')),
                );
                return;
              }
              Navigator.pop(ctx);
              try {
                final app = context.read<AppState>();
                final path = await app.storageService.downloadSticker(url.text);
                await app.stickerRepo.upsert(Sticker(
                  id: IdUtils.prefixed('stk'),
                  name: '网络表情',
                  localPath: path,
                  remoteUrl: url.text,
                ));
                await _load();
              } catch (e) {
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('下载失败：$e')),
                  );
                }
              }
            },
            child: const Text('添加'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.paper,
      appBar: AppBar(
        title: const Text('我的表情'),
        actions: [
          IconButton(
            icon: const Icon(Icons.link),
            tooltip: '通过链接添加',
            onPressed: _addFromUrl,
          ),
          IconButton(
            icon: const Icon(Icons.add),
            tooltip: '从相册添加',
            onPressed: _addFromAlbum,
          ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _stickers.isEmpty
              ? const Center(
                  child: Text('还没有表情包，点右上角 + 添加',
                      style: TextStyle(color: AppTheme.muted)))
              : GridView.builder(
                  padding: const EdgeInsets.all(12),
                  gridDelegate:
                      const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 4, mainAxisSpacing: 10,
                          crossAxisSpacing: 10),
                  itemCount: _stickers.length,
                  itemBuilder: (_, i) {
                    final s = _stickers[i];
                    return Stack(
                      children: [
                        Container(
                          decoration: BoxDecoration(
                            color: AppTheme.line,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: (s.localPath != null &&
                                  File(s.localPath!).existsSync())
                              ? ClipRRect(
                                  borderRadius: BorderRadius.circular(10),
                                  child: Image.file(
                                    File(s.localPath!),
                                    fit: BoxFit.cover,
                                  ),
                                )
                              : const Center(
                                  child: Icon(Icons.emoji_emotions_outlined)),
                        ),
                        Positioned(
                          top: 2,
                          right: 2,
                          child: GestureDetector(
                            onTap: () async {
                              await context
                                  .read<AppState>()
                                  .stickerRepo
                                  .delete(s.id);
                              _load();
                            },
                            child: const CircleAvatar(
                              radius: 11,
                              backgroundColor: Colors.black54,
                              child: Icon(Icons.close,
                                  size: 13, color: Colors.white),
                            ),
                          ),
                        ),
                      ],
                    );
                  },
                ),
    );
  }
}
