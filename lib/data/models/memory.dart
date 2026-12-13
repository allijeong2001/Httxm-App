import 'dart:convert';

/// 长期记忆摘要（参考 CWC / Conversation Working Context 方法论）。
///
/// CWC 核心原则落地：
///  1. 原始对话（messages 表）、精确锚点（pinnedTexts）、派生摘要（summary）
///     三者分开存储，summary 绝不覆盖原始 Turn。
///  2. 摘要带来源指纹 sourceHash：源头变了就标 stale，避免「记错还深信不疑」。
///  3. pinnedTexts 是 Exact Pin：最新、明确的纠正/约定被精确固定，
///     压缩时不会被摘要吞掉（对应「最新纠正优先，但不是全局 last-message-wins」）。
/// 每个 mask 一份，物理隔离。
class MemoryRecord {
  final String id;
  final String maskId;
  final String summary; // 派生摘要（有损表现，summary ⊂ bundle ⊂ CWC）
  final List<String> pinnedTexts; // 精确锚点：不被压缩的关键事实/纠正
  final String sourceHash; // 生成摘要时的来源指纹，用于判断是否 stale
  final int upToMessageIndex; // 已摘要到第几条（不含）
  final DateTime updatedAt;

  const MemoryRecord({
    required this.id,
    required this.maskId,
    required this.summary,
    this.pinnedTexts = const [],
    this.sourceHash = '',
    required this.upToMessageIndex,
    required this.updatedAt,
  });

  /// 判断摘要相对于给定来源是否已过期（对应 PDF「失败时诚实降级」）。
  bool isStaleAgainst(String currentSource) =>
      sourceHash.isNotEmpty && sourceHash != computeHash(currentSource);

  MemoryRecord copyWith({
    String? summary,
    List<String>? pinnedTexts,
    String? sourceHash,
    int? upToMessageIndex,
  }) =>
      MemoryRecord(
        id: id,
        maskId: maskId,
        summary: summary ?? this.summary,
        pinnedTexts: pinnedTexts ?? this.pinnedTexts,
        sourceHash: sourceHash ?? this.sourceHash,
        upToMessageIndex: upToMessageIndex ?? this.upToMessageIndex,
        updatedAt: DateTime.now(),
      );

  /// 轻量字符串指纹（无需额外依赖），只用于判断「来源是否变化」。
  static String computeHash(String input) {
    var h = 0;
    for (final c in input.runes) {
      h = ((h << 5) - h + c) & 0xFFFFFFFF;
    }
    return h.toRadixString(16);
  }

  Map<String, dynamic> toMap() => {
        'id': id,
        'mask_id': maskId,
        'summary': summary,
        'pinned_texts': jsonEncode(pinnedTexts),
        'source_hash': sourceHash,
        'up_to_message_index': upToMessageIndex,
        'updated_at': updatedAt.millisecondsSinceEpoch,
      };

  factory MemoryRecord.fromMap(Map<String, dynamic> map) => MemoryRecord(
        id: map['id'] as String,
        maskId: map['mask_id'] as String,
        summary: map['summary'] as String? ?? '',
        pinnedTexts: _decodePins(map['pinned_texts'] as String?),
        sourceHash: map['source_hash'] as String? ?? '',
        upToMessageIndex: map['up_to_message_index'] as int? ?? 0,
        updatedAt: DateTime.fromMillisecondsSinceEpoch(
            map['updated_at'] as int? ?? 0),
      );

  static List<String> _decodePins(String? raw) {
    if (raw == null || raw.isEmpty) return [];
    try {
      final decoded = jsonDecode(raw);
      if (decoded is List) return decoded.map((e) => e.toString()).toList();
    } catch (_) {}
    return [];
  }
}
