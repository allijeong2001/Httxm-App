import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:xiaoshouji/core/id_utils.dart';
import 'package:xiaoshouji/core/theme.dart';
import 'package:xiaoshouji/data/models/diary.dart';
import 'package:xiaoshouji/data/models/mask.dart';
import 'package:xiaoshouji/providers/app_state.dart';
import 'package:xiaoshouji/providers/mask_provider.dart';
import 'package:xiaoshouji/services/api_exception.dart';

/// 日记页。[maskId] 为 '' 表示「我的日记」，'__all__' 表示「他的日记」列表，
/// 其他为某个角色的日记。点 + 顶部显示「日记创作ing」，弹窗选角色生成。
class DiaryPage extends StatefulWidget {
  final String maskId;

  const DiaryPage({super.key, required this.maskId});

  @override
  State<DiaryPage> createState() => _DiaryPageState();
}

class _DiaryPageState extends State<DiaryPage> {
  List<Diary> _diaries = [];
  bool _loading = true;
  bool _creating = false;

  bool get _isMyDiary => widget.maskId.isEmpty;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final repo = context.read<AppState>().diaryRepo;
    if (widget.maskId == '__all__') {
      final masks = context.read<MaskProvider>().masks;
      final lists = await Future.wait(
          masks.map((m) => repo.getByMask(m.id)).toList());
      _diaries = lists.expand((x) => x).toList();
    } else {
      _diaries = await repo.getByMask(widget.maskId);
    }
    setState(() => _loading = false);
  }

  /// 点 + 选择角色生成日记。
  void _create() {
    final masks = context.read<MaskProvider>().masks;
    if (masks.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('请先创建一个面具')),
      );
      return;
    }
    showDialog(
      context: context,
      builder: (ctx) => SimpleDialog(
        title: const Text('选择角色生成日记'),
        children: masks
            .map((m) => SimpleDialogOption(
                  onPressed: () {
                    Navigator.pop(ctx);
                    _generate(m);
                  },
                  child: Text(m.name),
                ))
            .toList(),
      ),
    );
  }

  Future<void> _generate(Mask mask) async {
    final app = context.read<AppState>();
    final channel = await app.apiChannelRepo.getEnabled();
    if (channel == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('请先配置 API 渠道')),
      );
      return;
    }
    setState(() => _creating = true);
    try {
      final content = await app.aiService.generateDiary(
        mask: mask,
        channel: channel,
      );
      final diary = Diary(
        id: IdUtils.prefixed('diary'),
        maskId: mask.id,
        title: '${mask.name}的日记 · ${_today()}',
        content: content,
        createdAt: DateTime.now(),
      );
      await app.diaryRepo.upsert(diary);
      await _load();
    } on ApiException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.userMessage)),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('生成失败：$e')),
        );
      }
    } finally {
      if (mounted) setState(() => _creating = false);
    }
  }

  /// 手动新建「我的日记」（输入内容）。
  void _createMine() {
    final title = TextEditingController();
    final content = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('写日记'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(controller: title, decoration: const InputDecoration(hintText: '标题')),
            TextField(
                controller: content,
                maxLines: 6,
                decoration: const InputDecoration(hintText: '正文')),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('取消'),
          ),
          FilledButton(
            onPressed: () async {
              final diary = Diary(
                id: IdUtils.prefixed('diary'),
                maskId: '',
                title: title.text.isEmpty ? '无标题' : title.text,
                content: content.text,
                createdAt: DateTime.now(),
              );
              await context.read<AppState>().diaryRepo.upsert(diary);
              if (ctx.mounted) Navigator.pop(ctx);
              await _load();
            },
            child: const Text('保存'),
          ),
        ],
      ),
    );
  }

  String _today() =>
      '${DateTime.now().month}月${DateTime.now().day}日';

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.paper,
      appBar: AppBar(
        title: Text(_creating
            ? '日记创作ing…'
            : (_isMyDiary ? '我的日记' : '他的日记')),
      ),
      floatingActionButton: FloatingActionButton(
        backgroundColor: AppTheme.ink,
        onPressed: _creating
            ? null
            : (_isMyDiary ? _createMine : _create),
        child: _creating
            ? const CircularProgressIndicator(
                color: Colors.white, strokeWidth: 2)
            : const Icon(Icons.add, color: Colors.white),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _diaries.isEmpty
              ? const Center(
                  child: Text('还没有日记，点右下角 + 创建',
                      style: TextStyle(color: AppTheme.muted)))
              : ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: _diaries.length,
                  itemBuilder: (_, i) {
                    final d = _diaries[i];
                    return Card(
                      elevation: 0,
                      color: const Color(0xFFFAFAFA),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12)),
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(d.title,
                                style: const TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w600)),
                            const SizedBox(height: 8),
                            Text(d.content,
                                style: const TextStyle(
                                    fontSize: 13,
                                    height: 1.5,
                                    color: Color(0xFF444444))),
                          ],
                        ),
                      ),
                    );
                  },
                ),
    );
  }
}
