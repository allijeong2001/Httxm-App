import 'package:xiaoshouji/core/constants.dart';
import 'package:xiaoshouji/data/database/app_database.dart';
import 'package:xiaoshouji/data/models/diary.dart';
import 'package:xiaoshouji/data/models/memory.dart';
import 'package:xiaoshouji/data/models/sticker.dart';

/// 日记 / 表情 / 记忆 三个轻量仓库合并实现，减少文件碎片。
class DiaryRepository {
  final AppDatabase _db = AppDatabase.instance;

  Future<List<Diary>> getByMask(String maskId) async {
    final db = await _db.database;
    final rows = await db.query(
      AppConstants.tableDiaries,
      where: '${AppConstants.colMaskId} = ?',
      whereArgs: [maskId],
      orderBy: 'created_at DESC',
    );
    return rows.map(Diary.fromMap).toList();
  }

  Future<void> upsert(Diary diary) async {
    final db = await _db.database;
    await db.insert(AppConstants.tableDiaries, diary.toMap(),
        conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<void> delete(String id) async {
    final db = await _db.database;
    await db.delete(AppConstants.tableDiaries, where: 'id = ?', whereArgs: [id]);
  }
}

class StickerRepository {
  final AppDatabase _db = AppDatabase.instance;

  Future<List<Sticker>> getAll() async {
    final db = await _db.database;
    final rows = await db.query(AppConstants.tableStickers);
    return rows.map(Sticker.fromMap).toList();
  }

  Future<void> upsert(Sticker sticker) async {
    final db = await _db.database;
    await db.insert(AppConstants.tableStickers, sticker.toMap(),
        conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<void> delete(String id) async {
    final db = await _db.database;
    await db.delete(AppConstants.tableStickers, where: 'id = ?', whereArgs: [id]);
  }
}

class MemoryRepository {
  final AppDatabase _db = AppDatabase.instance;

  Future<MemoryRecord?> get(String maskId) async {
    final db = await _db.database;
    final rows = await db.query(
      AppConstants.tableMemories,
      where: '${AppConstants.colMaskId} = ?',
      whereArgs: [maskId],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return MemoryRecord.fromMap(rows.first);
  }

  Future<void> upsert(MemoryRecord record) async {
    final db = await _db.database;
    await db.insert(AppConstants.tableMemories, record.toMap(),
        conflictAlgorithm: ConflictAlgorithm.replace);
  }
}
