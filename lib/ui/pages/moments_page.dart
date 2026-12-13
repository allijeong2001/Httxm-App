import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:xiaoshouji/core/id_utils.dart';
import 'package:xiaoshouji/core/theme.dart';

/// 一条朋友圈动态：文字 + 本地图片路径 + 时间 + 点赞。
/// 全部只保存在本机（SharedPreferences 存元数据，图片存 App 沙盒），不上传云端。
class Moment {
  final String id;
  final String text;
  final List<String> images;
  final String time;
  final bool liked;

  Moment({
    required this.id,
    required this.text,
    required this.images,
    required this.time,
    this.liked = false,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'text': text,
        'images': images,
        'time': time,
        'liked': liked,
      };

  factory Moment.fromJson(Map<String, dynamic> m) => Moment(
        id: m['id'] as String? ?? '',
        text: m['text'] as String? ?? '',
        images: (m['images'] as List?)?.map((e) => e.toString()).toList() ?? [],
        time: m['time'] as String? ?? '',
        liked: m['liked'] as bool? ?? false,
      );
}

/// 朋友圈数据仓库：用 shared_preferences 存 JSON，避免改动数据库结构。
class MomentStore {
  static const _key = 'moments_v1';
  final List<Moment> _items = [];
  List<Moment> get items => List.unmodifiable(_items);

  Future<void> load() async {
    final sp = await SharedPreferences.getInstance();
    final raw = sp.getString(_key);
    _items.clear();
    if (raw != null && raw.isNotEmpty) {
      try {
        final list = jsonDecode(raw) as List;
        _items.addAll(list.map((e) => Moment.fromJson(e as Map<String, dynamic>)));
      } catch (_) {}
    }
  }

  Future<void> _save() async {
    final sp = await SharedPreferences.getInstance();
    await sp.setString(_key, jsonEncode(_items.map((m) => m.toJson()).toList()));
  }

  Future<void> add(Moment m) async {
    _items.insert(0, m);
    await _save();
  }

  Future<void> toggleLike(String id) async {
    final i = _items.indexWhere((m) => m.id == id);
    if (i < 0) return;
    final m = _items[i];
    _items[i] = Moment(
      id: m.id, text: m.text, images: m.images, time: m.time, liked: !m.liked,
    );
    await _save();
  }
}

/// 朋友圈页面：可发布图文动态（最多 9 张），本地持久化；可点赞。
class MomentsPage extends StatefulWidget {
  const MomentsPage({super.key});

  @override
  State<MomentsPage> createState() => _MomentsPageState();
}

class _MomentsPageState extends State<MomentsPage> {
  final MomentStore _store = MomentStore();
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _store.load().then((_) {
      if (mounted) setState(() => _loading = false);
    });
  }

  Future<void> _openCompose() async {
    final result = await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const _ComposePage()),
    );
    if (result == null || !mounted) return;
    final text = result['text'] as String? ?? '';
    final images = (result['images'] as List?)?.cast<String>() ?? [];
    if (text.trim().isEmpty && images.isEmpty) return;
    await _store.add(Moment(
      id: IdUtils.newId(),
      text: text.trim(),
      images: images,
      time: _nowLabel(),
    ));
    setState(() {});
  }

  static String _nowLabel() {
    final n = DateTime.now();
    return '${n.month}月${n.day}日 ${n.hour.toString().padLeft(2, '0')}:${n.minute.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.paper,
      appBar: AppBar(
        title: const Text('朋友圈'),
        actions: [
          IconButton(
            icon: const Icon(Icons.camera_alt_outlined),
            tooltip: '发布朋友圈',
            onPressed: _openCompose,
          ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _store.items.isEmpty
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(40),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: const [
                        Icon(Icons.photo_library_outlined,
                            size: 56, color: AppTheme.muted),
                        SizedBox(height: 16),
                        Text('还没有动态',
                            style: TextStyle(color: AppTheme.muted)),
                        SizedBox(height: 8),
                        Text('点右上角相机发布第一条朋友圈',
                            textAlign: TextAlign.center,
                            style: TextStyle(fontSize: 12, color: AppTheme.muted)),
                      ],
                    ),
                  ),
                )
              : ListView.separated(
                  itemCount: _store.items.length,
                  separatorBuilder: (_, __) => const Divider(height: 1),
                  itemBuilder: (_, i) => _buildMoment(_store.items[i]),
                ),
    );
  }

  Widget _buildMoment(Moment m) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const CircleAvatar(
                radius: 20,
                backgroundColor: AppTheme.line,
                child: Icon(Icons.person, color: AppTheme.muted, size: 22),
              ),
              const SizedBox(width: 10),
              const Text('我',
                  style: TextStyle(fontWeight: FontWeight.w600, fontSize: 15)),
            ],
          ),
          if (m.text.isNotEmpty) ...[
            const SizedBox(height: 10),
            Text(m.text, style: const TextStyle(fontSize: 15, height: 1.5)),
          ],
          if (m.images.isNotEmpty) ...[
            const SizedBox(height: 10),
            _buildImageGrid(m.images),
          ],
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(m.time,
                  style: const TextStyle(fontSize: 11, color: AppTheme.muted)),
              GestureDetector(
                onTap: () => _store.toggleLike(m.id).then((_) => setState(() {})),
                child: Row(
                  children: [
                    Icon(
                      m.liked ? Icons.favorite : Icons.favorite_border,
                      size: 18,
                      color: m.liked ? Colors.red : AppTheme.muted,
                    ),
                    const SizedBox(width: 4),
                    Text(m.liked ? '已赞' : '赞',
                        style: const TextStyle(fontSize: 12, color: AppTheme.muted)),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildImageGrid(List<String> images) {
    final count = images.length > 9 ? 9 : images.length;
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: count == 1 ? 1 : 3,
        crossAxisSpacing: 4,
        mainAxisSpacing: 4,
      ),
      itemCount: count,
      itemBuilder: (_, i) => GestureDetector(
        onTap: () => showDialog(
          context: context,
          builder: (_) => Dialog(
            backgroundColor: Colors.transparent,
            child: InteractiveViewer(
              child: Image.file(
                File(images[i]),
                fit: BoxFit.contain,
                errorBuilder: (_, __, ___) => const Icon(Icons.broken_image_outlined,
                    color: Colors.white, size: 48),
              ),
            ),
          ),
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(6),
          child: Image.file(
            File(images[i]),
            fit: BoxFit.cover,
            errorBuilder: (_, __, ___) => Container(
              color: AppTheme.line,
              child: const Icon(Icons.broken_image_outlined,
                  color: AppTheme.muted),
            ),
          ),
        ),
      ),
    );
  }
}

/// 发布页：文字输入 + 相册多选（最多 9 张），图片复制到 App 沙盒长期保存。
class _ComposePage extends StatefulWidget {
  const _ComposePage();

  @override
  State<_ComposePage> createState() => _ComposePageState();
}

class _ComposePageState extends State<_ComposePage> {
  final _controller = TextEditingController();
  final ImagePicker _picker = ImagePicker();
  final List<String> _images = [];
  bool _sending = false;

  Future<void> _pickImages() async {
    final remain = 9 - _images.length;
    if (remain <= 0) return;
    final picked = await _picker.pickMultiImage();
    if (picked == null || picked.isEmpty) return;
    final dir = await getApplicationDocumentsDirectory();
    final momDir = Directory('${dir.path}/xiaoshouji/moments');
    if (!await momDir.exists()) await momDir.create(recursive: true);
    for (final x in picked.take(remain)) {
      final ext = x.name.contains('.') ? '.${x.name.split('.').last}' : '.jpg';
      final dest = '${momDir.path}/${IdUtils.newId()}$ext';
      await File(x.path).copy(dest);
      _images.add(dest);
    }
    setState(() {});
  }

  Future<void> _publish() async {
    final text = _controller.text.trim();
    if (text.isEmpty && _images.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('写点什么或选张图片')),
      );
      return;
    }
    setState(() => _sending = true);
    await Future.delayed(const Duration(milliseconds: 250));
    if (!mounted) return;
    Navigator.pop(context, {'text': text, 'images': _images});
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.paper,
      appBar: AppBar(
        title: const Text('发布朋友圈'),
        actions: [
          TextButton(
            onPressed: _sending ? null : _publish,
            child: const Text('发表', style: TextStyle(fontWeight: FontWeight.w600)),
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TextField(
              controller: _controller,
              maxLines: 5,
              decoration: const InputDecoration(
                hintText: '这一刻的想法…（可留空只发图）',
                border: InputBorder.none,
                filled: false,
              ),
              style: const TextStyle(fontSize: 16, height: 1.5),
            ),
            const SizedBox(height: 12),
            if (_images.isNotEmpty)
              GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 3, crossAxisSpacing: 4, mainAxisSpacing: 4,
                ),
                itemCount: _images.length,
                itemBuilder: (_, i) => Stack(
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(6),
                      child: Image.file(
                        File(_images[i]),
                        fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) => Container(
                            color: AppTheme.line,
                            child: const Icon(Icons.broken_image_outlined,
                                color: AppTheme.muted)),
                      ),
                    ),
                    Positioned(
                      right: 2,
                      top: 2,
                      child: GestureDetector(
                        onTap: () => setState(() => _images.removeAt(i)),
                        child: Container(
                          decoration: const BoxDecoration(
                            color: Colors.black54, shape: BoxShape.circle,
                          ),
                          child: const Icon(Icons.close, size: 18, color: Colors.white),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: _images.length >= 9 ? null : _pickImages,
              icon: const Icon(Icons.add_photo_alternate_outlined),
              label: Text(_images.length >= 9 ? '最多 9 张' : '添加图片（${_images.length}/9）'),
            ),
          ],
        ),
      ),
    );
  }
}
