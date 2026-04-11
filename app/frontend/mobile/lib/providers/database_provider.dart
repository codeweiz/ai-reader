/// 数据库 Provider
///
/// 提供 AppDatabase 单例和各 DAO 实例。
/// 整个应用共享同一个数据库连接。
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../database/database.dart';
import '../database/daos/book_dao.dart';
import '../database/daos/bookmark_dao.dart';
import '../database/daos/book_chapter_dao.dart';
import '../database/daos/creation_dao.dart';
import '../database/daos/note_dao.dart';
import '../database/daos/plugin_dao.dart';
import '../database/daos/reading_progress_dao.dart';
import '../database/daos/reading_stats_dao.dart';
import '../database/daos/vocabulary_dao.dart';
import 'engine/dao_providers.dart';

/// 数据库实例 Provider
///
/// 需要在应用启动时通过 override 注入实际的 QueryExecutor。
/// 测试时注入 `NativeDatabase.memory()`。
///
/// 使用方式：
/// ```dart
/// ProviderScope(
///   overrides: [
///     databaseProvider.overrideWithValue(AppDatabase(executor)),
///   ],
///   child: const AIReaderApp(),
/// )
/// ```
final databaseProvider = Provider<AppDatabase>((ref) {
  throw UnimplementedError(
    '必须在 ProviderScope 中 override databaseProvider，'
    '注入实际的 AppDatabase 实例。',
  );
});

/// BookDao Provider
final bookDaoProvider = daoProvider<BookDao>((db) => BookDao(db));

/// BookmarkDao Provider
final bookmarkDaoProvider = daoProvider<BookmarkDao>((db) => BookmarkDao(db));

/// ReadingProgressDao Provider
final readingProgressDaoProvider = daoProvider<ReadingProgressDao>(
  (db) => ReadingProgressDao(db),
);

/// ReadingStatsDao Provider
final readingStatsDaoProvider = daoProvider<ReadingStatsDao>(
  (db) => ReadingStatsDao(db),
);

/// NoteDao Provider
final noteDaoProvider = daoProvider<NoteDao>((db) => NoteDao(db));

/// VocabularyDao Provider
final vocabularyDaoProvider = daoProvider<VocabularyDao>(
  (db) => VocabularyDao(db),
);

/// BookChapterDao Provider
final bookChapterDaoProvider = daoProvider<BookChapterDao>(
  (db) => BookChapterDao(db),
);

/// PluginDao Provider
final pluginDaoProvider = daoProvider<PluginDao>((db) => PluginDao(db));

/// CreationDao Provider
final creationDaoProvider = daoProvider<CreationDao>((db) => CreationDao(db));
