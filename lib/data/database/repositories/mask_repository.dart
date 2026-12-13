import 'package:xiaoshouji/core/constants.dart';
import 'package:xiaoshouji/core/id_utils.dart';
import 'package:xiaoshouji/data/database/app_database.dart';
import 'package:xiaoshouji/data/models/mask.dart';

/// 面具仓库。负责 CRUD，并负责创建默认面具。
class MaskRepository {
  final AppDatabase _db = AppDatabase.instance;

  Future<List<Mask>> getAll() async {
    final db = await _db.database;
    final rows = await db.query(
      AppConstants.tableMasks,
      orderBy: 'updated_at DESC',
    );
    return rows.map(Mask.fromMap).toList();
  }

  Future<Mask?> getById(String id) async {
    final db = await _db.database;
    final rows = await db.query(
      AppConstants.tableMasks,
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return Mask.fromMap(rows.first);
  }

  Future<void> upsert(Mask mask) async {
    final db = await _db.database;
    await db.insert(
      AppConstants.tableMasks,
      mask.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> delete(String id) async {
    final db = await _db.database;
    final batch = db.batch();
    batch.delete(AppConstants.tableMasks, where: 'id = ?', whereArgs: [id]);
    // 级联删除该面具的所有关联数据，彻底防止残留串味。
    batch.delete(AppConstants.tableMessages,
        where: '${AppConstants.colMaskId} = ?', whereArgs: [id]);
    batch.delete(AppConstants.tableDiaries,
        where: '${AppConstants.colMaskId} = ?', whereArgs: [id]);
    batch.delete(AppConstants.tableMemories,
        where: '${AppConstants.colMaskId} = ?', whereArgs: [id]);
    await batch.commit(noResult: true);
  }

  /// 应用首次启动时创建一个默认面具。
  Future<Mask> ensureDefault() async {
    final all = await getAll();
    if (all.isNotEmpty) return all.first;
    final now = DateTime.now();
    final mask = Mask(
      id: IdUtils.prefixed('mask'),
      name: AppConstants.defaultName,
      wechatId: 'xiaoshouji_01',
      persona: AppConstants.defaultPersona,
      replyIntervalSeconds: AppConstants.defaultReplyIntervalSeconds,
      memorySummaryRounds: AppConstants.defaultMemorySummaryRounds,
      createdAt: now,
      updatedAt: now,
    );
    await upsert(mask);
    return mask;
  }
}
