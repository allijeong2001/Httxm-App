import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:xiaoshouji/core/id_utils.dart';
import 'package:xiaoshouji/core/theme.dart';
import 'package:xiaoshouji/core/utils/url_utils.dart';
import 'package:xiaoshouji/data/models/api_channel.dart';
import 'package:xiaoshouji/providers/app_state.dart';
import 'package:xiaoshouji/services/api_exception.dart';

/// API 渠道配置：右上角 + 添加。强制 OpenAI 标准格式，
/// Base URL 实时预览归一化后的完整地址，防止 //v1 或重复 /v1。
class ApiConfigPage extends StatefulWidget {
  const ApiConfigPage({super.key});

  @override
  State<ApiConfigPage> createState() => _ApiConfigPageState();
}

class _ApiConfigPageState extends State<ApiConfigPage> {
  List<ApiChannel> _channels = [];
  bool _loaded = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    _channels = await context.read<AppState>().apiChannelRepo.getAll();
    setState(() => _loaded = true);
  }

  void _openEditor([ApiChannel? channel]) async {
    final result = await Navigator.push<ApiChannel>(
      context,
      MaterialPageRoute(
        builder: (_) => ApiEditorPage(channel: channel),
      ),
    );
    if (result != null) {
      final repo = context.read<AppState>().apiChannelRepo;
      await repo.upsert(result);
      await repo.setOnlyEnabled(result.id);
      _load();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.paper,
      appBar: AppBar(
        title: const Text('API 渠道'),
        actions: [
          IconButton(
            icon: const Icon(Icons.add),
            onPressed: () => _openEditor(),
          ),
        ],
      ),
      body: !_loaded
          ? const Center(child: CircularProgressIndicator())
          : _channels.isEmpty
              ? const Center(
                  child: Text('还没有渠道，点右上角 + 添加',
                      style: TextStyle(color: AppTheme.muted)))
              : ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: _channels.length,
                  itemBuilder: (_, i) {
                    final c = _channels[i];
                    return ListTile(
                      leading: Icon(
                        c.enabled
                            ? Icons.check_circle
                            : Icons.radio_button_unchecked,
                        size: 20,
                      ),
                      title: Text(c.name),
                      subtitle: Text(
                        '${c.model} · ${UrlUtils.originOf(c.baseUrl)}',
                        style: const TextStyle(fontSize: 12),
                      ),
                      onTap: () => _openEditor(c),
                      trailing: IconButton(
                        icon: const Icon(Icons.delete_outline, size: 18),
                        onPressed: () async {
                          await context
                              .read<AppState>()
                              .apiChannelRepo
                              .delete(c.id);
                          _load();
                        },
                      ),
                    );
                  },
                ),
    );
  }
}

/// 渠道编辑页。
class ApiEditorPage extends StatefulWidget {
  final ApiChannel? channel;

  const ApiEditorPage({super.key, this.channel});

  @override
  State<ApiEditorPage> createState() => _ApiEditorPageState();
}

class _ApiEditorPageState extends State<ApiEditorPage> {
  late final TextEditingController _name;
  late final TextEditingController _key;
  late final TextEditingController _base;
  late final TextEditingController _path;
  late final TextEditingController _model;
  String _preview = '';
  bool _testing = false;

  @override
  void initState() {
    super.initState();
    final c = widget.channel;
    _name = TextEditingController(text: c?.name ?? '');
    _key = TextEditingController(text: c?.apiKey ?? '');
    _base = TextEditingController(text: c?.baseUrl ?? '');
    _path = TextEditingController(text: c?.apiPath ?? '');
    _model = TextEditingController(text: c?.model ?? 'gpt-4o-mini');
    _base.addListener(_updatePreview);
    _path.addListener(_updatePreview);
    _updatePreview();
  }

  void _updatePreview() {
    setState(() {
      _preview =
          UrlUtils.buildChatCompletionsUrl(_base.text, customPath: _path.text);
    });
  }

  @override
  void dispose() {
    _name.dispose();
    _key.dispose();
    _base.dispose();
    _path.dispose();
    _model.dispose();
    super.dispose();
  }

  void _save() {
    if (_base.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('请填写 Base URL')),
      );
      return;
    }
    Navigator.pop(
      context,
      ApiChannel(
        id: widget.channel?.id ?? IdUtils.prefixed('api'),
        name: _name.text.trim().isEmpty ? '未命名渠道' : _name.text.trim(),
        apiKey: _key.text.trim(),
        baseUrl: _base.text.trim(),
        apiPath: _path.text.trim(),
        model: _model.text.trim().isEmpty ? 'gpt-4o-mini' : _model.text.trim(),
        enabled: true,
      ),
    );
  }

  Future<void> _test() async {
    setState(() => _testing = true);
    final app = context.read<AppState>();
    final probe = ApiChannel(
      id: 'probe',
      name: 'test',
      apiKey: _key.text.trim(),
      baseUrl: _base.text.trim(),
      apiPath: _path.text.trim(),
      model: _model.text.trim(),
    );
    try {
      final result = await app.apiService.testChannel(probe);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('连接成功：$result')),
        );
      }
    } on ApiException catch (e) {
      if (mounted) {
        showDialog(
          context: context,
          builder: (_) => AlertDialog(
            title: const Text('连接失败'),
            content: Text(e.userMessage),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('知道了'),
              ),
            ],
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _testing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.channel == null ? '添加渠道' : '编辑渠道'),
        actions: [TextButton(onPressed: _save, child: const Text('保存'))],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          TextField(
            controller: _name,
            decoration: const InputDecoration(labelText: 'API 名称'),
          ),
          const SizedBox(height: 14),
          TextField(
            controller: _key,
            obscureText: true,
            decoration: const InputDecoration(labelText: 'API Key'),
          ),
          const SizedBox(height: 14),
          TextField(
            controller: _base,
            decoration: const InputDecoration(
              labelText: 'API Base URL',
              hintText: 'https://api.xxx.com 或 https://api.xxx.com/v1',
            ),
          ),
          const SizedBox(height: 14),
          TextField(
            controller: _path,
            decoration: const InputDecoration(
              labelText: 'API 路径（可选）',
              hintText: '留空自动拼 /v1/chat/completions',
            ),
          ),
          const SizedBox(height: 14),
          TextField(
            controller: _model,
            decoration: const InputDecoration(labelText: '选择模型'),
          ),
          const SizedBox(height: 18),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppTheme.line,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('最终请求地址（自动清洗）',
                    style: TextStyle(
                        fontSize: 12,
                        color: AppTheme.muted,
                        fontWeight: FontWeight.w600)),
                const SizedBox(height: 6),
                Text(_preview,
                    style: const TextStyle(
                        fontSize: 13, fontFamily: 'monospace')),
              ],
            ),
          ),
          const SizedBox(height: 20),
          OutlinedButton.icon(
            onPressed: _testing ? null : _test,
            icon: _testing
                ? const SizedBox(
                    width: 14,
                    height: 14,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.network_check),
            label: const Text('测试连接'),
          ),
        ],
      ),
    );
  }
}
