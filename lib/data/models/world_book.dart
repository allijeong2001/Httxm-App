/// 世界书条目（参考 SillyTavern 高级逻辑）。
/// 与世界书相关的记忆/注入规则都可绑定到特定 mask，
/// [includeMasks]/[excludeMasks] 用 JSON 数组字符串存储。
class WorldBook {
  final String id;
  final String name;
  final bool enabled;
  final String content; // 注入内容
  final String injectionRoles; // 'user' / 'assistant' / 'both'
  final List<String> primaryKeys; // 主关键词
  final String triggerLogic; // AND ANY / OR ANY / NOT ANY / ALWAYS
  final List<String> includeMasks; // 角色过滤器：仅这些面具生效，空=全部
  final List<String> excludeMasks; // 排除特定面具
  final int sticky; // Sticky：触发后保持多少轮
  final int cooldown; // Cooldown：冷却多少轮
  final int insertionOrder; // 插入顺序（越小越靠前）
  final int lastTriggeredRound; // 内部：上次触发轮次，用于冷却判断

  const WorldBook({
    required this.id,
    required this.name,
    this.enabled = true,
    this.content = '',
    this.injectionRoles = 'both',
    this.primaryKeys = const [],
    this.triggerLogic = 'ALWAYS',
    this.includeMasks = const [],
    this.excludeMasks = const [],
    this.sticky = 0,
    this.cooldown = 0,
    this.insertionOrder = 100,
    this.lastTriggeredRound = -9999,
  });

  /// 判断该书在当前轮次、当前面具下是否应注入。
  bool shouldInject({
    required String maskId,
    required int currentRound,
    required String latestUserText,
  }) {
    if (!enabled) return false;
    if (includeMasks.isNotEmpty && !includeMasks.contains(maskId)) return false;
    if (excludeMasks.contains(maskId)) return false;
    if (currentRound - lastTriggeredRound < cooldown) return false;
    if (currentRound - lastTriggeredRound <= sticky && sticky > 0) return true;

    switch (triggerLogic) {
      case 'ALWAYS':
        return true;
      case 'AND ANY':
        return primaryKeys.isNotEmpty &&
            primaryKeys.any((k) => latestUserText.contains(k));
      case 'NOT ANY':
        return primaryKeys.isNotEmpty &&
            !primaryKeys.any((k) => latestUserText.contains(k));
      case 'OR ANY':
      default:
        return primaryKeys.isEmpty ||
            primaryKeys.any((k) => latestUserText.contains(k));
    }
  }

  WorldBook markTriggered(int currentRound) =>
      copyWith(lastTriggeredRound: currentRound);

  WorldBook copyWith({
    String? name,
    bool? enabled,
    String? content,
    String? injectionRoles,
    List<String>? primaryKeys,
    String? triggerLogic,
    List<String>? includeMasks,
    List<String>? excludeMasks,
    int? sticky,
    int? cooldown,
    int? insertionOrder,
    int? lastTriggeredRound,
  }) =>
      WorldBook(
        id: id,
        name: name ?? this.name,
        enabled: enabled ?? this.enabled,
        content: content ?? this.content,
        injectionRoles: injectionRoles ?? this.injectionRoles,
        primaryKeys: primaryKeys ?? this.primaryKeys,
        triggerLogic: triggerLogic ?? this.triggerLogic,
        includeMasks: includeMasks ?? this.includeMasks,
        excludeMasks: excludeMasks ?? this.excludeMasks,
        sticky: sticky ?? this.sticky,
        cooldown: cooldown ?? this.cooldown,
        insertionOrder: insertionOrder ?? this.insertionOrder,
        lastTriggeredRound: lastTriggeredRound ?? this.lastTriggeredRound,
      );

  Map<String, dynamic> toMap() => {
        'id': id,
        'name': name,
        'enabled': enabled ? 1 : 0,
        'content': content,
        'injection_roles': injectionRoles,
        'primary_keys': primaryKeys.join(','),
        'trigger_logic': triggerLogic,
        'include_masks': includeMasks.join(','),
        'exclude_masks': excludeMasks.join(','),
        'sticky': sticky,
        'cooldown': cooldown,
        'insertion_order': insertionOrder,
        'last_triggered_round': lastTriggeredRound,
      };

  factory WorldBook.fromMap(Map<String, dynamic> map) => WorldBook(
        id: map['id'] as String,
        name: map['name'] as String? ?? '',
        enabled: (map['enabled'] as int? ?? 1) == 1,
        content: map['content'] as String? ?? '',
        injectionRoles: map['injection_roles'] as String? ?? 'both',
        primaryKeys: _split((map['primary_keys'] as String?) ?? ''),
        triggerLogic: map['trigger_logic'] as String? ?? 'ALWAYS',
        includeMasks: _split((map['include_masks'] as String?) ?? ''),
        excludeMasks: _split((map['exclude_masks'] as String?) ?? ''),
        sticky: map['sticky'] as int? ?? 0,
        cooldown: map['cooldown'] as int? ?? 0,
        insertionOrder: map['insertion_order'] as int? ?? 100,
        lastTriggeredRound: map['last_triggered_round'] as int? ?? -9999,
      );

  static List<String> _split(String raw) => raw
      .split(',')
      .map((e) => e.trim())
      .where((e) => e.isNotEmpty)
      .toList();
}
