import 'package:xiaoshouji/core/constants.dart';
import 'package:xiaoshouji/data/database/app_database.dart';
import 'package:xiaoshouji/data/models/chat_message.dart';

/// 消息仓库。所有查询强制带 mask_id，这是防串味的最后一道防线。
class MessageRepository {
  final AppDatabase _db = AppDatabase.instance;

  /// 分页拉取某个面具的聊天记录。[limit]/[offset] 用于向上加载历史。
  Future<List<ChatMessage>> getMessages(
    String maskId, {
    int limit = 100,
    int offset = 0,
  }) async {
    final db = await _db.database;
    final rows = await db.query(
      AppConstants.tableMessages,
      where: '${AppConstants.colMaskId} = ?',
      whereArgs: [maskId], // 强制隔离
      orderBy: 'created_at ASC',
      limit: limit,
      offset: offset,
    );
    return rows.map(ChatMessage.fromMap).toList();
  }

  /// 取最近 N 条，用于组装上下文。
  Future<List<ChatMessage>> getRecent(String maskId, int n) async {
    final db = await _db.database;
    final rows = await db.query(
      AppConstants.tableMessages,
      where: '${AppConstants.colMaskId} = ?',
      whereArgs: [maskId],
      orderBy: 'created_at DESC',
      limit: n,
    );
    return rows.map(ChatMessage.fromMap).toList().reversed.toList();
  }

  /// 统计消息总数（用于摘要水位判断）。
  Future<int> count(String maskId) async {
    final db = await _db.database;
    final result = await db.rawQuery(
      'SELECT COUNT(*) AS c FROM ${AppConstants.tableMessages} WHERE ${AppConstants.colMaskId} = ?',
      [maskId],
    );
    return result.first['c'] as int? ?? 0;
  }

  Future<void> insert(ChatMessage message) async {
    final db = await _db.database;
    await db.insert(
      AppConstants.tableMessages,
      message.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> updateMandarin(String id, String mandarin) async {
    final db = await _db.database;
    await db.update(
      AppConstants.tableMessages,
      {'mandarin_text': mandarin},
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<void> clearAll(String maskId) async {
    final db = await _db.database;
    await db.delete(
      AppConstants.tableMessages,
      where: '${AppConstants.colMaskId} = ?',
      whereArgs: [maskId],
    );
  }
}
