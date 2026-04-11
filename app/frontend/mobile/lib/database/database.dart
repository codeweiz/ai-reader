/// Drift 本地数据库定义
///
/// 使用 Drift（SQLite）作为本地数据主存储。
/// 所有 CRUD 先写本地，联网时后台同步到云端。
library;

import 'package:drift/drift.dart';

import 'tables/book_chapters.dart';
import 'tables/bookmarks.dart';
import 'tables/books.dart';
import 'tables/creations.dart';
import 'tables/notes.dart';
import 'tables/plugins.dart';
import 'tables/reading_progress.dart';
import 'tables/reading_stats.dart';
import 'tables/vocabulary.dart';

part 'database.g.dart';

/// 应用数据库
///
/// 包含所有本地表：书籍、章节、阅读进度、阅读统计、笔记、
/// 书签、生词本、插件、创作。
/// 使用 `NativeDatabase` 持久化到 SQLite 文件，
/// 测试时使用 `NativeDatabase.memory()` 内存数据库。
@DriftDatabase(
  tables: [
    Books,
    BookChapters,
    Bookmarks,
    ReadingProgressEntries,
    ReadingStatsEntries,
    Notes,
    VocabularyEntries,
    Plugins,
    Creations,
  ],
)
class AppDatabase extends _$AppDatabase {
  AppDatabase(super.e);

  @override
  int get schemaVersion => 2;

  @override
  MigrationStrategy get migration {
    return MigrationStrategy(
      onCreate: (Migrator m) async {
        await m.createAll();
      },
      onUpgrade: (Migrator m, int from, int to) async {
        if (from < 2) {
          // v1 → v2: 新增 6 张表
          await m.createTable(bookChapters);
          await m.createTable(bookmarks);
          await m.createTable(readingStatsEntries);
          await m.createTable(vocabularyEntries);
          await m.createTable(plugins);
          await m.createTable(creations);
          // v1 → v2: 已有表新增列
          await m.addColumn(books, books.description);
          await m.addColumn(books, books.publisher);
          await m.addColumn(books, books.isbn);
          await m.addColumn(books, books.publishedDate);
          await m.addColumn(books, books.deletedAt);
          await m.addColumn(notes, notes.color);
          await m.addColumn(notes, notes.deletedAt);
          await m.addColumn(
            readingProgressEntries,
            readingProgressEntries.deletedAt,
          );
        }
      },
    );
  }
}
