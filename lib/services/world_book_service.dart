import 'package:xiaoshouji/data/database/repositories/world_book_repository.dart';
import 'package:xiaoshouji/data/models/world_book.dart';

/// 世界书引擎：根据触发逻辑、角色过滤、冷却/粘性选出应注入的条目，
/// 并按插入顺序拼成 system 提示词片段。
class WorldBookService {
  final WorldBookRepository _repo = WorldBookRepository();

  /// 返回按 insertionOrder 排序后、需要注入的内容片段。
  Future<List<String>> buildInjections({
    required String maskId,
    required int currentRound,
    required String latestUserText,
  }) async {
    final all = await _repo.getAll();
    final picked = <WorldBook>[];
    for (final book in all) {
      if (book.shouldInject(
        maskId: maskId,
        currentRound: currentRound,
        latestUserText: latestUserText,
      )) {
        picked.add(book);
        // 更新触发轮次（冷却计时用）。
        await _repo.upsert(book.markTriggered(currentRound));
      }
    }
    picked.sort((a, b) => a.insertionOrder.compareTo(b.insertionOrder));
    return picked.map((b) => '[世界书：${b.name}]\n${b.content}').toList();
  }
}
