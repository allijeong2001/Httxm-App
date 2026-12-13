import 'package:flutter/foundation.dart';
import 'package:xiaoshouji/data/database/app_database.dart';
import 'package:xiaoshouji/data/database/repositories/api_channel_repository.dart';
import 'package:xiaoshouji/data/database/repositories/content_repository.dart';
import 'package:xiaoshouji/data/database/repositories/mask_repository.dart';
import 'package:xiaoshouji/data/database/repositories/message_repository.dart';
import 'package:xiaoshouji/data/database/repositories/world_book_repository.dart';
import 'package:xiaoshouji/services/ai_service.dart';
import 'package:xiaoshouji/services/api_service.dart';
import 'package:xiaoshouji/services/memory_service.dart';
import 'package:xiaoshouji/services/storage_service.dart';
import 'package:xiaoshouji/services/translation_service.dart';
import 'package:xiaoshouji/services/world_book_service.dart';

/// 全局服务定位器：集中实例化所有 service / repository，
/// 便于 Provider 与各个页面共享同一份状态，避免重复初始化数据库。
class AppState with ChangeNotifier {
  late final ApiService apiService;
  late final MemoryService memoryService;
  late final WorldBookService worldBookService;
  late final AiService aiService;
  late final TranslationService translationService;
  late final StorageService storageService;

  late final MaskRepository maskRepo;
  late final MessageRepository messageRepo;
  late final ApiChannelRepository apiChannelRepo;
  late final WorldBookRepository worldBookRepo;
  late final DiaryRepository diaryRepo;
  late final StickerRepository stickerRepo;
  late final MemoryRepository memoryRepo;

  bool _initialized = false;
  bool get initialized => _initialized;

  Future<void> init() async {
    if (_initialized) return;
    await AppDatabase.instance.database; // 触发建表

    maskRepo = MaskRepository();
    messageRepo = MessageRepository();
    apiChannelRepo = ApiChannelRepository();
    worldBookRepo = WorldBookRepository();
    diaryRepo = DiaryRepository();
    stickerRepo = StickerRepository();
    memoryRepo = MemoryRepository();

    apiService = ApiService();
    memoryService = MemoryService();
    worldBookService = WorldBookService();
    aiService = AiService(
      api: apiService,
      memory: memoryService,
      worldBook: worldBookService,
    );
    translationService = TranslationService(apiService);
    storageService = StorageService();

    aiService.setChannelProvider(() => apiChannelRepo.getEnabled());

    await maskRepo.ensureDefault();
    _initialized = true;
    notifyListeners();
  }

  @override
  void dispose() {
    apiService.dispose();
    super.dispose();
  }
}
