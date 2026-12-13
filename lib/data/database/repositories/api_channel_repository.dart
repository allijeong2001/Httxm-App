import 'package:xiaoshouji/core/constants.dart';
import 'package:xiaoshouji/data/database/app_database.dart';
import 'package:xiaoshouji/data/models/api_channel.dart';

class ApiChannelRepository {
  final AppDatabase _db = AppDatabase.instance;

  Future<List<ApiChannel>> getAll() async {
    final db = await _db.database;
    final rows = await db.query(AppConstants.tableApiChannels);
    return rows.map(ApiChannel.fromMap).toList();
  }

  Future<ApiChannel?> getEnabled() async {
    final all = await getAll();
    for (final c in all) {
      if (c.enabled) return c;
    }
    return null;
  }

  Future<void> upsert(ApiChannel channel) async {
    final db = await _db.database;
    await db.insert(
      AppConstants.tableApiChannels,
      channel.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> delete(String id) async {
    final db = await _db.database;
    await db.delete(
      AppConstants.tableApiChannels,
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  /// 只保留一个启用渠道：设置某个为启用时，其余置为禁用。
  Future<void> setOnlyEnabled(String id) async {
    final db = await _db.database;
    final batch = db.batch();
    batch.update(AppConstants.tableApiChannels, {'enabled': 0});
    batch.update(
      AppConstants.tableApiChannels,
      {'enabled': 1},
      where: 'id = ?',
      whereArgs: [id],
    );
    await batch.commit(noResult: true);
  }
}
