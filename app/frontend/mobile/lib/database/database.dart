/// Drift 本地数据库定义
///
/// 使用 Drift（SQLite）作为本地数据主存储。
/// 所有 CRUD 先写本地，联网时后台同步到云端。
library;

import 'package:drift/drift.dart';

import 'tables/books.dart';
import 'tables/notes.dart';
import 'tables/reading_progress.dart';

part 'database.g.dart';

/// 应用数据库
///
/// 包含所有本地表：书籍、阅读进度、笔记。
/// 使用 `NativeDatabase` 持久化到 SQLite 文件，
/// 测试时使用 `NativeDatabase.memory()` 内存数据库。
@DriftDatabase(tables: [Books, ReadingProgressEntries, Notes])
class AppDatabase extends _$AppDatabase {
  AppDatabase(super.e);

  @override
  int get schemaVersion => 1;

  @override
  MigrationStrategy get migration {
    return MigrationStrategy(
      onCreate: (Migrator m) async {
        await m.createAll();
      },
      onUpgrade: (Migrator m, int from, int to) async {
        // 后续版本迁移逻辑在此添加
      },
    );
  }
}
