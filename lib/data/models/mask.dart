/// 面具 = 一个 AI 角色。
/// 每个面具拥有独立的人设、头像、背景、聊天记录与长期记忆。
/// [id] 即 mask_id，是所有业务表的隔离键。
class Mask {
  final String id;
  final String name; // 备注
  final String wechatId; // 展示用的「微信号」
  final String? avatarPath; // 本地相册头像路径
  final String? backgroundPath; // 本地相册背景图路径
  final String persona; // 对方人设 Prompt
  final String personality; // 性格
  final String speakingHabit; // 口癖
  final int replyIntervalSeconds; // 回复间隔（秒）
  final int memorySummaryRounds; // N 轮后触发总结
  final String? summaryModel; // 指定的总结模型
  final bool autoTranslate; // 自动翻译开关
  final bool proactiveMessage; // AI 主动发消息开关
  final bool birthdayGiftEnabled; // 生日礼物开关
  final DateTime createdAt;
  final DateTime updatedAt;

  const Mask({
    required this.id,
    required this.name,
    required this.wechatId,
    this.avatarPath,
    this.backgroundPath,
    required this.persona,
    this.personality = '',
    this.speakingHabit = '',
    this.replyIntervalSeconds = 2,
    this.memorySummaryRounds = 20,
    this.summaryModel,
    this.autoTranslate = false,
    this.proactiveMessage = false,
    this.birthdayGiftEnabled = true,
    required this.createdAt,
    required this.updatedAt,
  });

  Mask copyWith({
    String? name,
    String? wechatId,
    String? avatarPath,
    bool clearAvatar = false,
    String? backgroundPath,
    bool clearBackground = false,
    String? persona,
    String? personality,
    String? speakingHabit,
    int? replyIntervalSeconds,
    int? memorySummaryRounds,
    String? summaryModel,
    bool clearSummaryModel = false,
    bool? autoTranslate,
    bool? proactiveMessage,
    bool? birthdayGiftEnabled,
  }) {
    return Mask(
      id: id,
      name: name ?? this.name,
      wechatId: wechatId ?? this.wechatId,
      avatarPath: clearAvatar ? null : (avatarPath ?? this.avatarPath),
      backgroundPath:
          clearBackground ? null : (backgroundPath ?? this.backgroundPath),
      persona: persona ?? this.persona,
      personality: personality ?? this.personality,
      speakingHabit: speakingHabit ?? this.speakingHabit,
      replyIntervalSeconds:
          replyIntervalSeconds ?? this.replyIntervalSeconds,
      memorySummaryRounds: memorySummaryRounds ?? this.memorySummaryRounds,
      summaryModel:
          clearSummaryModel ? null : (summaryModel ?? this.summaryModel),
      autoTranslate: autoTranslate ?? this.autoTranslate,
      proactiveMessage: proactiveMessage ?? this.proactiveMessage,
      birthdayGiftEnabled: birthdayGiftEnabled ?? this.birthdayGiftEnabled,
      createdAt: createdAt,
      updatedAt: DateTime.now(),
    );
  }

  Map<String, dynamic> toMap() => {
        'id': id,
        'name': name,
        'wechat_id': wechatId,
        'avatar_path': avatarPath,
        'background_path': backgroundPath,
        'persona': persona,
        'personality': personality,
        'speaking_habit': speakingHabit,
        'reply_interval_seconds': replyIntervalSeconds,
        'memory_summary_rounds': memorySummaryRounds,
        'summary_model': summaryModel,
        'auto_translate': autoTranslate ? 1 : 0,
        'proactive_message': proactiveMessage ? 1 : 0,
        'birthday_gift_enabled': birthdayGiftEnabled ? 1 : 0,
        'created_at': createdAt.millisecondsSinceEpoch,
        'updated_at': updatedAt.millisecondsSinceEpoch,
      };

  factory Mask.fromMap(Map<String, dynamic> map) => Mask(
        id: map['id'] as String,
        name: map['name'] as String,
        wechatId: map['wechat_id'] as String? ?? '',
        avatarPath: map['avatar_path'] as String?,
        backgroundPath: map['background_path'] as String?,
        persona: map['persona'] as String? ?? '',
        personality: map['personality'] as String? ?? '',
        speakingHabit: map['speaking_habit'] as String? ?? '',
        replyIntervalSeconds: map['reply_interval_seconds'] as int? ?? 2,
        memorySummaryRounds: map['memory_summary_rounds'] as int? ?? 20,
        summaryModel: map['summary_model'] as String?,
        autoTranslate: (map['auto_translate'] as int? ?? 0) == 1,
        proactiveMessage: (map['proactive_message'] as int? ?? 0) == 1,
        birthdayGiftEnabled: (map['birthday_gift_enabled'] as int? ?? 1) == 1,
        createdAt: DateTime.fromMillisecondsSinceEpoch(
            map['created_at'] as int? ?? 0),
        updatedAt: DateTime.fromMillisecondsSinceEpoch(
            map['updated_at'] as int? ?? 0),
      );
}
