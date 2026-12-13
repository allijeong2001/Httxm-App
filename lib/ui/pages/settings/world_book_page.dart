import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:xiaoshouji/core/id_utils.dart';
import 'package:xiaoshouji/core/theme.dart';
import 'package:xiaoshouji/data/models/mask.dart';
import 'package:xiaoshouji/data/models/world_book.dart';
import 'package:xiaoshouji/providers/app_state.dart';
import 'package:xiaoshouji/providers/mask_provider.dart';

/// 世界书列表页：备忘录样式，左侧黄色竖条。
class WorldBookPage extends StatefulWidget {
  const WorldBookPage({super.key});

  @override
  State<WorldBookPage> createState() => _WorldBookPageState();
}

class _WorldBookPageState extends State<WorldBookPage> {
  List<WorldBook> _books = [];
  bool _loaded = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    _books = await context.read<AppState>().worldBookRepo.getAll();
    setState(() => _loaded = true);
  }

  Future<void> _toggle(WorldBook book) async {
    final updated = book.copyWith(enabled: !book.enabled);
    await context.read<AppState>().worldBookRepo.upsert(updated);
    _load();
  }

  Future<void> _delete(WorldBook book) async {
    await context.read<AppState>().worldBookRepo.delete(book.id);
    _load();
  }

  void _openEditor([WorldBook? book]) async {
    final masks = context.read<MaskProvider>().masks;
    final result = await Navigator.push<WorldBook>(
      context,
      MaterialPageRoute(
        builder: (_) => WorldBookEditorPage(book: book, masks: masks),
      ),
    );
    if (result != null) {
      await context.read<AppState>().worldBookRepo.upsert(result);
      _load();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFFAFAF7),
      appBar: AppBar(
        title: const Text('世界书'),
        backgroundColor: const Color(0xFFFAFAF7),
      ),
      floatingActionButton: FloatingActionButton(
        backgroundColor: AppTheme.ink,
        onPressed: () => _openEditor(),
        child: const Icon(Icons.add, color: Colors.white),
      ),
      body: !_loaded
          ? const Center(child: CircularProgressIndicator())
          : _books.isEmpty
              ? const Center(
                  child: Text('还没有世界书，点右下角 + 添加',
                      style: TextStyle(color: AppTheme.muted)))
              : ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: _books.length,
                  itemBuilder: (_, i) {
                    final b = _books[i];
                    return _memoCard(b);
                  },
                ),
    );
  }

  Widget _memoCard(WorldBook b) {
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(6),
        boxShadow: [
          BoxShadow(
              color: Colors.black.withOpacity(0.04), blurRadius: 8),
        ],
      ),
      child: Row(
        children: [
          // 左侧黄色竖条（备忘录风格）
          Container(
            width: 5,
            height: 96,
            color: b.enabled ? const Color(0xFFF5C518) : const Color(0xFFE5E5E5),
          ),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(b.name,
                            style: const TextStyle(
                                fontSize: 15, fontWeight: FontWeight.w600)),
                      ),
                      Switch(
                        value: b.enabled,
                        onChanged: (_) => _toggle(b),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    b.content.isEmpty ? '（空内容）' : b.content,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style:
                        const TextStyle(fontSize: 13, color: AppTheme.muted),
                  ),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      _tag(b.triggerLogic),
                      const SizedBox(width: 6),
                      _tag('注入:${b.injectionRoles}'),
                      const Spacer(),
                      IconButton(
                        icon: const Icon(Icons.edit_outlined, size: 18),
                        onPressed: () => _openEditor(b),
                      ),
                      IconButton(
                        icon: const Icon(Icons.delete_outline, size: 18),
                        onPressed: () => _delete(b),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _tag(String text) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
        decoration: BoxDecoration(
          color: AppTheme.line,
          borderRadius: BorderRadius.circular(4),
        ),
        child: Text(text, style: const TextStyle(fontSize: 10)),
      );
}

/// 世界书编辑页：基础字段 + 高级设置。
class WorldBookEditorPage extends StatefulWidget {
  final WorldBook? book;
  final List<Mask> masks;

  const WorldBookEditorPage({super.key, this.book, required this.masks});

  @override
  State<WorldBookEditorPage> createState() => _WorldBookEditorPageState();
}

class _WorldBookEditorPageState extends State<WorldBookEditorPage> {
  late WorldBook _book;
  late final TextEditingController _name;
  late final TextEditingController _content;
  late final TextEditingController _keys;
  late final TextEditingController _sticky;
  late final TextEditingController _cooldown;
  late final TextEditingController _order;

  @override
  void initState() {
    super.initState();
    _book = widget.book ??
        WorldBook(id: IdUtils.prefixed('wb'), name: '新世界书');
    _name = TextEditingController(text: _book.name);
    _content = TextEditingController(text: _book.content);
    _keys = TextEditingController(text: _book.primaryKeys.join(','));
    _sticky = TextEditingController(text: _book.sticky.toString());
    _cooldown = TextEditingController(text: _book.cooldown.toString());
    _order = TextEditingController(text: _book.insertionOrder.toString());
  }

  @override
  void dispose() {
    _name.dispose();
    _content.dispose();
    _keys.dispose();
    _sticky.dispose();
    _cooldown.dispose();
    _order.dispose();
    super.dispose();
  }

  void _save() {
    final result = _book.copyWith(
      name: _name.text.trim(),
      content: _content.text,
      primaryKeys: _keys.text
          .split(',')
          .map((e) => e.trim())
          .where((e) => e.isNotEmpty)
          .toList(),
      sticky: int.tryParse(_sticky.text) ?? 0,
      cooldown: int.tryParse(_cooldown.text) ?? 0,
      insertionOrder: int.tryParse(_order.text) ?? 100,
    );
    Navigator.pop(context, result);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.book == null ? '新建世界书' : '编辑世界书'),
        actions: [TextButton(onPressed: _save, child: const Text('保存'))],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          TextField(
            controller: _name,
            decoration: const InputDecoration(labelText: '名称'),
          ),
          const SizedBox(height: 14),
          TextField(
            controller: _content,
            maxLines: 6,
            decoration: const InputDecoration(
                labelText: '内容', alignLabelWithHint: true),
          ),
          const SizedBox(height: 14),
          TextField(
            controller: _keys,
            decoration:
                const InputDecoration(labelText: '主关键词（英文逗号分隔）'),
          ),
          const SizedBox(height: 18),
          const Text('注入角色', style: TextStyle(fontWeight: FontWeight.w600)),
          Wrap(
            children: ['user', 'assistant', 'both'].map((role) {
              return ChoiceChip(
                label: Text(role),
                selected: _book.injectionRoles == role,
                onSelected: (_) =>
                    setState(() => _book = _book.copyWith(injectionRoles: role)),
              );
            }).toList(),
          ),
          const SizedBox(height: 18),
          const Text('触发逻辑', style: TextStyle(fontWeight: FontWeight.w600)),
          Wrap(
            children: ['ALWAYS', 'AND ANY', 'OR ANY', 'NOT ANY'].map((logic) {
              return ChoiceChip(
                label: Text(logic),
                selected: _book.triggerLogic == logic,
                onSelected: (_) =>
                    setState(() => _book = _book.copyWith(triggerLogic: logic)),
              );
            }).toList(),
          ),
          const SizedBox(height: 18),
          const Text('作用范围', style: TextStyle(fontWeight: FontWeight.w600)),
          const SizedBox(height: 6),
          Text('包含面具（不选=全部）',
              style: TextStyle(fontSize: 12, color: AppTheme.muted)),
          Wrap(
            children: widget.masks.map((m) {
              final selected = _book.includeMasks.contains(m.id);
              return FilterChip(
                label: Text(m.name),
                selected: selected,
                onSelected: (v) {
                  final list = List<String>.from(_book.includeMasks);
                  v ? list.add(m.id) : list.remove(m.id);
                  setState(
                      () => _book = _book.copyWith(includeMasks: list));
                },
              );
            }).toList(),
          ),
          const SizedBox(height: 6),
          Text('排除面具',
              style: TextStyle(fontSize: 12, color: AppTheme.muted)),
          Wrap(
            children: widget.masks.map((m) {
              final selected = _book.excludeMasks.contains(m.id);
              return FilterChip(
                label: Text(m.name),
                selected: selected,
                onSelected: (v) {
                  final list = List<String>.from(_book.excludeMasks);
                  v ? list.add(m.id) : list.remove(m.id);
                  setState(
                      () => _book = _book.copyWith(excludeMasks: list));
                },
              );
            }).toList(),
          ),
          const SizedBox(height: 18),
          const Text('时间与预算', style: TextStyle(fontWeight: FontWeight.w600)),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _sticky,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(labelText: 'Sticky 轮数'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: TextField(
                  controller: _cooldown,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(labelText: 'Cooldown 轮数'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: TextField(
                  controller: _order,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(labelText: '插入顺序'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
