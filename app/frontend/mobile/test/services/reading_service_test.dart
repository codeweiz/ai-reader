/// ReadingService 单元测试
///
/// 使用内存数据库测试阅读进度和书签逻辑。
import 'package:flutter_test/flutter_test.dart';

import 'package:ai_reader/database/database.dart';
import 'package:ai_reader/database/daos/bookmark_dao.dart';
import 'package:ai_reader/database/daos/reading_progress_dao.dart';
import 'package:ai_reader/services/reading_service.dart';

import '../database/engine/test_helpers.dart';

void main() {
  late AppDatabase db;
  late ReadingProgressDao progressDao;
  late BookmarkDao bookmarkDao;
  late ReadingService service;

  setUp(() {
    db = createTestDatabase();
    progressDao = ReadingProgressDao(db);
    bookmarkDao = BookmarkDao(db);
    service = ReadingService(
      readingProgressDao: progressDao,
      bookmarkDao: bookmarkDao,
    );
  });

  tearDown(() async {
    await db.close();
  });

  group('ReadingService', () {
    test('updatePosition 应更新进度位置', () async {
      // 先创建进度记录
      await progressDao.upsertProgress(
        testReadingProgress(id: 'p-1', bookId: 'book-1'),
      );

      await service.updatePosition('book-1', 3, 0.75);

      final updated = await progressDao.getProgressByBookId('book-1');
      expect(updated!.currentChapter, 3);
      expect(updated.currentPosition, 0.75);
    });

    test('endSession 应累加阅读时长', () async {
      await progressDao.upsertProgress(
        testReadingProgress(
          id: 'p-1',
          bookId: 'book-1',
          totalReadingSeconds: 100,
        ),
      );

      await service.endSession('book-1', 60);

      final updated = await progressDao.getProgressByBookId('book-1');
      expect(updated!.totalReadingSeconds, 160);
    });

    test('toggleBookmark 不存在时应创建书签并返回 true', () async {
      final created = await service.toggleBookmark('book-1', 1, 0.5);

      expect(created, isTrue);
      final bookmarks = await bookmarkDao.getBookmarksByBookId('book-1');
      expect(bookmarks, hasLength(1));
      expect(bookmarks.first.position, 0.5);
    });

    test('toggleBookmark 已存在时应删除书签并返回 false', () async {
      // 先创建一个书签
      await service.toggleBookmark('book-1', 1, 0.5);
      expect(await bookmarkDao.getBookmarksByBookId('book-1'), hasLength(1));

      // 再次切换同一位置
      final removed = await service.toggleBookmark('book-1', 1, 0.5);

      expect(removed, isFalse);
      final bookmarks = await bookmarkDao.getBookmarksByBookId('book-1');
      expect(bookmarks, isEmpty);
    });

    test('toggleBookmark 可附带标题', () async {
      await service.toggleBookmark('book-1', 1, 0.3, title: '重要段落');

      final bookmarks = await bookmarkDao.getBookmarksByBookId('book-1');
      expect(bookmarks.first.title, '重要段落');
    });

    test('getContinueReadingList 应按最后阅读时间倒序', () async {
      final earlier = DateTime(2024, 1, 1);
      final later = DateTime(2024, 6, 1);

      await progressDao.upsertProgress(
        testReadingProgress(
          id: 'p-1',
          bookId: 'book-1',
          lastReadAt: earlier,
          createdAt: earlier,
          updatedAt: earlier,
        ),
      );
      await progressDao.upsertProgress(
        testReadingProgress(
          id: 'p-2',
          bookId: 'book-2',
          lastReadAt: later,
          createdAt: later,
          updatedAt: later,
        ),
      );

      final list = await service.getContinueReadingList();

      expect(list, hasLength(2));
      expect(list.first.bookId, 'book-2');
    });
  });
}
