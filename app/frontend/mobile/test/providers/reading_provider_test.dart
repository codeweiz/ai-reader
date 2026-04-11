/// 阅读 Provider 测试
///
/// 验证 readingProgressProvider、bookmarksProvider 和
/// continueReadingProvider 正确连接数据库。
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:ai_reader/database/database.dart';
import 'package:ai_reader/database/daos/bookmark_dao.dart';
import 'package:ai_reader/database/daos/reading_progress_dao.dart';
import 'package:ai_reader/providers/database_provider.dart';
import 'package:ai_reader/providers/reading_provider.dart';

import '../database/engine/test_helpers.dart';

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

  group('readingProgressProvider', () {
    test('无进度时应返回 null', () async {
      final progress = await container.read(
        readingProgressProvider('book-1').future,
      );

      expect(progress, isNull);
    });

    test('有进度时应返回对应数据', () async {
      final dao = ReadingProgressDao(db);
      await dao.upsertProgress(
        testReadingProgress(id: 'p-1', bookId: 'book-1', currentChapter: 3),
      );

      final progress = await container.read(
        readingProgressProvider('book-1').future,
      );

      expect(progress, isNotNull);
      expect(progress!.currentChapter, 3);
    });
  });

  group('bookmarksProvider', () {
    test('无书签时应返回空列表', () async {
      final bookmarks = await container.read(
        bookmarksProvider('book-1').future,
      );

      expect(bookmarks, isEmpty);
    });

    test('有书签时应返回对应数据', () async {
      final dao = BookmarkDao(db);
      await dao.upsert(testBookmark(id: 'bm-1', bookId: 'book-1'));

      final bookmarks = await container.read(
        bookmarksProvider('book-1').future,
      );

      expect(bookmarks, hasLength(1));
    });
  });

  group('continueReadingProvider', () {
    test('无进度时应返回空列表', () async {
      final list = await container.read(continueReadingProvider.future);
      expect(list, isEmpty);
    });

    test('有进度时应按最后阅读时间排序', () async {
      final dao = ReadingProgressDao(db);
      final earlier = DateTime(2024, 1, 1);
      final later = DateTime(2024, 6, 1);

      await dao.upsertProgress(
        testReadingProgress(
          id: 'p-1',
          bookId: 'book-1',
          lastReadAt: earlier,
          createdAt: earlier,
          updatedAt: earlier,
        ),
      );
      await dao.upsertProgress(
        testReadingProgress(
          id: 'p-2',
          bookId: 'book-2',
          lastReadAt: later,
          createdAt: later,
          updatedAt: later,
        ),
      );

      final list = await container.read(continueReadingProvider.future);

      expect(list, hasLength(2));
      expect(list.first.bookId, 'book-2');
    });
  });
}
