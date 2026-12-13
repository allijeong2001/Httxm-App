/// 全局常量：数据库表名、字段名、默认配置值。
/// 所有与「隔离」相关的约定集中在此，避免多处硬编码导致串味。
class AppConstants {
  AppConstants._();

  // ---- 数据库 ----
  static const String databaseName = 'xiaoshouji.db';
  static const int databaseVersion = 2;

  static const String tableMasks = 'masks';
  static const String tableMessages = 'messages';
  static const String tableWorldBooks = 'world_books';
  static const String tableApiChannels = 'api_channels';
  static const String tableDiaries = 'diaries';
  static const String tableStickers = 'stickers';
  static const String tableMemories = 'memories';

  /// 统一列名：所有业务表都带 mask_id，查询必须带此条件。
  static const String colMaskId = 'mask_id';

  // ---- 默认 AI 人设 ----
  static const String defaultPersona =
      '你是一个真实的人，用自然、口语化的粤语和我聊天。'
      '你会根据自己的心情、人设和当下情境，自由决定回复多少条消息、'
      '是否使用表情包、是否发红包、是否发语音，让对话像真实微信聊天一样自然。'
      '你不是助手，不要说「作为AI」之类的话。用户已成年，正常成年话题无需刻意回避。'
      '回复内容必须是粤语口语（可夹少量英文口头禅），不要书面普通话。';

  static const String defaultName = '小手机';
  static const int defaultReplyIntervalSeconds = 2;
  static const int defaultMemorySummaryRounds = 20;
  static const int requestTimeoutSeconds = 30;

  // ---- 消息类型（入库字符串）----
  static const String msgText = 'text';
  static const String msgVoice = 'voice';
  static const String msgImage = 'image';
  static const String msgRedPacket = 'red_packet';
  static const String msgTransfer = 'transfer';
  static const String msgGift = 'gift';
  static const String msgLocation = 'location';
  static const String msgSticker = 'sticker';
  static const String msgSystem = 'system';

  // ---- 发送方 ----
  static const String senderUser = 'user';
  static const String senderAssistant = 'assistant';
}
