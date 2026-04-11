/// 全部 DAO Provider 测试
///
/// 验证所有新增的 DAO Provider 都能正确创建实例。
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:ai_reader/database/database.dart';
import 'package:ai_reader/database/daos/bookmark_dao.dart';
import 'package:ai_reader/database/daos/book_chapter_dao.dart';
import 'package:ai_reader/database/daos/creation_dao.dart';
import 'package:ai_reader/database/daos/note_dao.dart';
import 'package:ai_reader/database/daos/plugin_dao.dart';
import 'package:ai_reader/database/daos/reading_progress_dao.dart';
import 'package:ai_reader/database/daos/reading_stats_dao.dart';
import 'package:ai_reader/database/daos/vocabulary_dao.dart';
import 'package:ai_reader/providers/database_provider.dart';

void main() {
  late AppDatabase db;
  late ProviderContainer container;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    container = ProviderContainer(
      overrides: [databaseProvider.overrideWithValue(db)],
    );
  });

  tearDown(() async {
    container.dispose();
    await db.close();
  });

  group('DAO Providers', () {
    test('bookmarkDaoProvider 应返回 BookmarkDao 实例', () {
      expect(container.read(bookmarkDaoProvider), isA<BookmarkDao>());
    });

    test('readingProgressDaoProvider 应返回 ReadingProgressDao 实例', () {
      expect(
        container.read(readingProgressDaoProvider),
        isA<ReadingProgressDao>(),
      );
    });

    test('readingStatsDaoProvider 应返回 ReadingStatsDao 实例', () {
      expect(container.read(readingStatsDaoProvider), isA<ReadingStatsDao>());
    });

    test('noteDaoProvider 应返回 NoteDao 实例', () {
      expect(container.read(noteDaoProvider), isA<NoteDao>());
    });

    test('vocabularyDaoProvider 应返回 VocabularyDao 实例', () {
      expect(container.read(vocabularyDaoProvider), isA<VocabularyDao>());
    });

    test('bookChapterDaoProvider 应返回 BookChapterDao 实例', () {
      expect(container.read(bookChapterDaoProvider), isA<BookChapterDao>());
    });

    test('pluginDaoProvider 应返回 PluginDao 实例', () {
      expect(container.read(pluginDaoProvider), isA<PluginDao>());
    });

    test('creationDaoProvider 应返回 CreationDao 实例', () {
      expect(container.read(creationDaoProvider), isA<CreationDao>());
    });
  });
}
