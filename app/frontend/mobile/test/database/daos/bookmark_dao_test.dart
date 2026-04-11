/// BookmarkDao 单元测试
///
/// 使用 NativeDatabase.memory() 内存数据库测试所有 DAO 方法。
import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:flutter_test/flutter_test.dart';

import 'package:ai_reader/database/database.dart';
import 'package:ai_reader/database/daos/bookmark_dao.dart';

import '../engine/test_helpers.dart';

void main() {
  late AppDatabase db;
  late BookmarkDao dao;

  setUp(() {
    db = createTestDatabase();
    dao = BookmarkDao(db);
  });

  tearDown(() async {
    await db.close();
  });

  group('BookmarkDao', () {
    test('插入书签后应能查询到', () async {
      await dao.upsert(testBookmark());

      final all = await dao.getAllActive();

      expect(all, hasLength(1));
      expect(all.first.id, 'test-bookmark-1');
      expect(all.first.bookId, 'test-book-1');
      expect(all.first.position, 0.5);
    });

    test('按书籍 ID 查询应返回匹配书签', () async {
      await dao.upsert(testBookmark(id: 'bm-1', bookId: 'book-a'));
      await dao.upsert(testBookmark(id: 'bm-2', bookId: 'book-b'));
      await dao.upsert(testBookmark(id: 'bm-3', bookId: 'book-a'));

      final result = await dao.getBookmarksByBookId('book-a');

      expect(result, hasLength(2));
      expect(result.every((b) => b.bookId == 'book-a'), isTrue);
    });

    test('按书籍 ID 查询应按位置升序排列', () async {
      await dao.upsert(
        testBookmark(id: 'bm-1', bookId: 'book-a', position: 0.8),
      );
      await dao.upsert(
        testBookmark(id: 'bm-2', bookId: 'book-a', position: 0.2),
      );
      await dao.upsert(
        testBookmark(id: 'bm-3', bookId: 'book-a', position: 0.5),
      );

      final result = await dao.getBookmarksByBookId('book-a');

      expect(result[0].position, 0.2);
      expect(result[1].position, 0.5);
      expect(result[2].position, 0.8);
    });

    test('软删除后应从 getBookmarksByBookId 消失', () async {
      await dao.upsert(testBookmark(id: 'bm-del', bookId: 'book-a'));

      await dao.softDelete('bm-del');

      final result = await dao.getBookmarksByBookId('book-a');
      expect(result, isEmpty);
    });

    test('watchBookmarksByBookId 应在数据变化时发出新事件', () async {
      final stream = dao.watchBookmarksByBookId('book-a');

      expect(await stream.first, isEmpty);

      await dao.upsert(testBookmark(id: 'bm-w', bookId: 'book-a'));
      final after = await stream.first;
      expect(after, hasLength(1));
    });

    test('getUnsynced 应返回需要同步的书签', () async {
      await dao.upsert(testBookmark(id: 'bm-sync', needsSync: true));
      await dao.upsert(testBookmark(id: 'bm-done', needsSync: false));

      final unsynced = await dao.getUnsynced();

      expect(unsynced, hasLength(1));
      expect(unsynced.first.id, 'bm-sync');
    });
  });
}
