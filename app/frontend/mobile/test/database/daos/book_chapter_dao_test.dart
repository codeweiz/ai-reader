/// BookChapterDao 单元测试
///
/// 使用 NativeDatabase.memory() 内存数据库测试所有 DAO 方法。
/// 注意：BookChapterDao 无 SoftDeleteMixin，使用硬删除。
import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:flutter_test/flutter_test.dart';

import 'package:ai_reader/database/database.dart';
import 'package:ai_reader/database/daos/book_chapter_dao.dart';

import '../engine/test_helpers.dart';

void main() {
  late AppDatabase db;
  late BookChapterDao dao;

  setUp(() {
    db = createTestDatabase();
    dao = BookChapterDao(db);
  });

  tearDown(() async {
    await db.close();
  });

  group('BookChapterDao', () {
    test('插入章节后应能查询到', () async {
      await dao.upsert(testBookChapter());

      final all = await dao.getAll();

      expect(all, hasLength(1));
      expect(all.first.title, '第一章');
      expect(all.first.bookId, 'test-book-1');
    });

    test('按书籍 ID 查询应返回匹配章节', () async {
      await dao.upsert(testBookChapter(id: 'c-1', bookId: 'book-a'));
      await dao.upsert(testBookChapter(id: 'c-2', bookId: 'book-b'));
      await dao.upsert(testBookChapter(id: 'c-3', bookId: 'book-a'));

      final result = await dao.getChaptersByBookId('book-a');

      expect(result, hasLength(2));
      expect(result.every((c) => c.bookId == 'book-a'), isTrue);
    });

    test('按书籍 ID 查询应按章节索引升序排列', () async {
      await dao.upsert(
        testBookChapter(
          id: 'c-3',
          bookId: 'book-a',
          chapterIndex: 3,
          title: '第三章',
        ),
      );
      await dao.upsert(
        testBookChapter(
          id: 'c-1',
          bookId: 'book-a',
          chapterIndex: 1,
          title: '第一章',
        ),
      );
      await dao.upsert(
        testBookChapter(
          id: 'c-2',
          bookId: 'book-a',
          chapterIndex: 2,
          title: '第二章',
        ),
      );

      final result = await dao.getChaptersByBookId('book-a');

      expect(result[0].chapterIndex, 1);
      expect(result[1].chapterIndex, 2);
      expect(result[2].chapterIndex, 3);
    });

    test('获取顶层章节应排除有 parentId 的章节', () async {
      await dao.upsert(
        testBookChapter(id: 'top-1', bookId: 'book-a', title: '第一部'),
      );
      await dao.upsert(
        testBookChapter(
          id: 'sub-1',
          bookId: 'book-a',
          parentId: 'top-1',
          title: '第一章',
          depth: 1,
        ),
      );

      final topLevel = await dao.getTopLevelChapters('book-a');

      expect(topLevel, hasLength(1));
      expect(topLevel.first.title, '第一部');
    });

    test('批量插入应一次性写入多个章节', () async {
      final chapters = [
        testBookChapter(id: 'c-1', chapterIndex: 0, title: '引言'),
        testBookChapter(id: 'c-2', chapterIndex: 1, title: '第一章'),
        testBookChapter(id: 'c-3', chapterIndex: 2, title: '第二章'),
      ];

      await dao.insertChapters(chapters);

      final result = await dao.getChaptersByBookId('test-book-1');
      expect(result, hasLength(3));
    });

    test('deleteChaptersByBookId 应硬删除所有关联章节', () async {
      await dao.upsert(testBookChapter(id: 'c-1', bookId: 'book-a'));
      await dao.upsert(testBookChapter(id: 'c-2', bookId: 'book-a'));
      await dao.upsert(testBookChapter(id: 'c-3', bookId: 'book-b'));

      final deletedCount = await dao.deleteChaptersByBookId('book-a');

      expect(deletedCount, 2);
      final remaining = await dao.getAll();
      expect(remaining, hasLength(1));
      expect(remaining.first.bookId, 'book-b');
    });

    test('watchChaptersByBookId 应在数据变化时发出新事件', () async {
      final stream = dao.watchChaptersByBookId('book-a');

      expect(await stream.first, isEmpty);

      await dao.upsert(testBookChapter(id: 'c-w', bookId: 'book-a'));
      final after = await stream.first;
      expect(after, hasLength(1));
    });

    test('getUnsynced 应返回需要同步的章节', () async {
      await dao.upsert(testBookChapter(id: 'c-sync', needsSync: true));
      await dao.upsert(testBookChapter(id: 'c-done', needsSync: false));

      final unsynced = await dao.getUnsynced();

      expect(unsynced, hasLength(1));
      expect(unsynced.first.id, 'c-sync');
    });
  });
}
