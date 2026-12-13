import 'package:xiaoshouji/core/constants.dart';
import 'package:xiaoshouji/data/database/app_database.dart';
import 'package:xiaoshouji/data/models/world_book.dart';

class WorldBookRepository {
  final AppDatabase _db = AppDatabase.instance;

  Future<List<WorldBook>> getAll() async {
    final db = await _db.database;
    final rows = await db.query(
      AppConstants.tableWorldBooks,
      orderBy: 'insertion_order ASC',
    );
    return rows.map(WorldBook.fromMap).toList();
  }

  Future<void> upsert(WorldBook book) async {
    final db = await _db.database;
    await db.insert(
      AppConstants.tableWorldBooks,
      book.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> delete(String id) async {
    final db = await _db.database;
    await db.delete(
      AppConstants.tableWorldBooks,
      where: 'id = ?',
      whereArgs: [id],
    );
  }
}
