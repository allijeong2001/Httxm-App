import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';
import 'package:xiaoshouji/core/constants.dart';

// 向下游 repository 暴露 sqflite 符号（如 ConflictAlgorithm），
// 避免每个仓库重复 import。
export 'package:sqflite/sqflite.dart';

/// 本地数据库单例。纯本地存储，不上云。
/// 所有业务表都含 mask_id 列并建索引，从物理层面支持面具隔离。
class AppDatabase {
  AppDatabase._();
  static final AppDatabase instance = AppDatabase._();

  Database? _db;

  Future<Database> get database async {
    _db ??= await _open();
    return _db!;
  }

  Future<Database> _open() async {
    final dir = await getDatabasesPath();
    final path = p.join(dir, AppConstants.databaseName);
    return openDatabase(
      path,
      version: AppConstants.databaseVersion,
      onCreate: _create,
      onUpgrade: _upgrade,
    );
  }

  Future<void> _create(Database db, int version) async {
    await db.execute('''
      CREATE TABLE ${AppConstants.tableMasks} (
        id TEXT PRIMARY KEY,
        name TEXT NOT NULL,
        wechat_id TEXT,
        avatar_path TEXT,
        background_path TEXT,
        persona TEXT,
        personality TEXT,
        speaking_habit TEXT,
        reply_interval_seconds INTEGER DEFAULT 2,
        memory_summary_rounds INTEGER DEFAULT 20,
        summary_model TEXT,
        auto_translate INTEGER DEFAULT 0,
        proactive_message INTEGER DEFAULT 0,
        birthday_gift_enabled INTEGER DEFAULT 1,
        created_at INTEGER NOT NULL,
        updated_at INTEGER NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE ${AppConstants.tableMessages} (
        id TEXT PRIMARY KEY,
        mask_id TEXT NOT NULL,
        sender TEXT NOT NULL,
        type TEXT NOT NULL,
        content TEXT,
        raw_text TEXT,
        mandarin_text TEXT,
        media_path TEXT,
        extra_json TEXT,
        created_at INTEGER NOT NULL
      )
    ''');
    await db.execute(
      'CREATE INDEX idx_messages_mask ON ${AppConstants.tableMessages}(mask_id, created_at)',
    );

    await db.execute('''
      CREATE TABLE ${AppConstants.tableWorldBooks} (
        id TEXT PRIMARY KEY,
        name TEXT,
        enabled INTEGER DEFAULT 1,
        content TEXT,
        injection_roles TEXT,
        primary_keys TEXT,
        trigger_logic TEXT,
        include_masks TEXT,
        exclude_masks TEXT,
        sticky INTEGER DEFAULT 0,
        cooldown INTEGER DEFAULT 0,
        insertion_order INTEGER DEFAULT 100,
        last_triggered_round INTEGER DEFAULT -9999
      )
    ''');

    await db.execute('''
      CREATE TABLE ${AppConstants.tableApiChannels} (
        id TEXT PRIMARY KEY,
        name TEXT,
        api_key TEXT,
        base_url TEXT,
        api_path TEXT,
        model TEXT,
        enabled INTEGER DEFAULT 1
      )
    ''');

    await db.execute('''
      CREATE TABLE ${AppConstants.tableDiaries} (
        id TEXT PRIMARY KEY,
        mask_id TEXT NOT NULL,
        title TEXT,
        content TEXT,
        cover_path TEXT,
        created_at INTEGER NOT NULL
      )
    ''');
    await db.execute(
      'CREATE INDEX idx_diaries_mask ON ${AppConstants.tableDiaries}(mask_id)',
    );

    await db.execute('''
      CREATE TABLE ${AppConstants.tableStickers} (
        id TEXT PRIMARY KEY,
        name TEXT,
        local_path TEXT,
        remote_url TEXT,
        owner_mask_id TEXT
      )
    ''');

    await db.execute('''
      CREATE TABLE ${AppConstants.tableMemories} (
        id TEXT PRIMARY KEY,
        mask_id TEXT NOT NULL,
        summary TEXT,
        pinned_texts TEXT DEFAULT '[]',
        source_hash TEXT DEFAULT '',
        up_to_message_index INTEGER DEFAULT 0,
        updated_at INTEGER NOT NULL
      )
    ''');
    await db.execute(
      'CREATE UNIQUE INDEX idx_memory_mask ON ${AppConstants.tableMemories}(mask_id)',
    );
  }

  Future<void> _upgrade(Database db, int oldV, int newV) async {
    // v1 -> v2：记忆表增加「精确锚点」与「来源指纹」两列（CWC 方法论）。
    if (oldV < 2) {
      await db.execute(
        "ALTER TABLE ${AppConstants.tableMemories} ADD COLUMN pinned_texts TEXT DEFAULT '[]'",
      );
      await db.execute(
        "ALTER TABLE ${AppConstants.tableMemories} ADD COLUMN source_hash TEXT DEFAULT ''",
      );
    }
  }

  Future<void> close() async {
    final db = _db;
    if (db != null) {
      await db.close();
      _db = null;
    }
  }
}
