/// SoftDeleteMixin 单元测试
///
/// 通过 BookDao 测试 SoftDeleteMixin 提供的软删除操作。
/// 使用内存数据库，每个测试用例独立隔离。
import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:flutter_test/flutter_test.dart';

import 'package:ai_reader/database/database.dart';
import 'package:ai_reader/database/daos/book_dao.dart';

import 'test_helpers.dart';

void main() {
  late AppDatabase db;
  late BookDao dao;

  setUp(() {
    db = createTestDatabase();
    dao = BookDao(db);
  });

  tearDown(() async {
    await db.close();
  });

  group('SoftDeleteMixin', () {
    group('softDelete', () {
      test('应设置 deletedAt 和 needsSync', () async {
        await dao.upsert(testBook(id: 'soft-del', needsSync: false));

        final beforeDelete = await dao.getById('soft-del');
        expect(beforeDelete!.deletedAt, isNull);
        expect(beforeDelete.needsSync, isFalse);

        final count = await dao.softDelete('soft-del');
        expect(count, 1);

        final afterDelete = await dao.getById('soft-del');
        expect(afterDelete!.deletedAt, isNotNull);
        expect(afterDelete.needsSync, isTrue);
      });

      test('软删除后 getById 仍能找到（CrudMixin 不过滤 deleted）', () async {
        await dao.upsert(testBook(id: 'still-findable'));
        await dao.softDelete('still-findable');

        final result = await dao.getById('still-findable');
        expect(result, isNotNull);
        expect(result!.deletedAt, isNotNull);
      });

      test('不存在的 ID 应返回 0', () async {
        final count = await dao.softDelete('nonexistent');
        expect(count, 0);
      });
    });

    group('getAllActive', () {
      test('应排除已软删除的行', () async {
        await dao.upsert(testBook(id: 'active-book', title: '活跃书'));
        await dao.upsert(testBook(id: 'deleted-book', title: '已删书'));
        await dao.softDelete('deleted-book');

        final active = await dao.getAllActive();

        expect(active, hasLength(1));
        expect(active.first.id, 'active-book');
      });

      test('全部删除后应返回空列表', () async {
        await dao.upsert(testBook(id: 'book-1'));
        await dao.softDelete('book-1');

        final active = await dao.getAllActive();
        expect(active, isEmpty);
      });

      test('应按 updatedAt 倒序排列', () async {
        final earlier = DateTime(2024, 1, 1);
        final later = DateTime(2024, 6, 1);

        await dao.upsert(
          testBook(
            id: 'old',
            title: '旧',
            updatedAt: earlier,
            createdAt: earlier,
          ),
        );
        await dao.upsert(
          testBook(id: 'new', title: '新', updatedAt: later, createdAt: later),
        );

        final active = await dao.getAllActive();
        expect(active.first.id, 'new');
        expect(active.last.id, 'old');
      });
    });

    group('watchAllActive', () {
      test('应排除已软删除的行', () async {
        await dao.upsert(testBook(id: 'watch-active'));
        await dao.upsert(testBook(id: 'watch-deleted'));

        // 初始两条
        final stream = dao.watchAllActive();
        var result = await stream.first;
        expect(result, hasLength(2));

        // 软删除一条后应只剩一条
        await dao.softDelete('watch-deleted');
        result = await stream.first;
        expect(result, hasLength(1));
        expect(result.first.id, 'watch-active');
      });
    });

    group('selectActive 与业务查询组合', () {
      test('getBooksByCategory 不应返回已删除的书', () async {
        await dao.upsert(
          testBook(id: 'fiction-alive', title: '活着', category: '小说'),
        );
        await dao.upsert(
          testBook(id: 'fiction-dead', title: '已删小说', category: '小说'),
        );
        await dao.softDelete('fiction-dead');

        final fictionBooks = await dao.getBooksByCategory('小说');

        expect(fictionBooks, hasLength(1));
        expect(fictionBooks.first.id, 'fiction-alive');
      });

      test('searchBooks 不应返回已删除的书', () async {
        await dao.upsert(testBook(id: 'search-alive', title: 'Flutter 实战'));
        await dao.upsert(testBook(id: 'search-dead', title: 'Flutter 入门'));
        await dao.softDelete('search-dead');

        final results = await dao.searchBooks('Flutter');

        expect(results, hasLength(1));
        expect(results.first.id, 'search-alive');
      });
    });

    group('softDelete 后 getAllActive 找不到', () {
      test('验证软删除与 getAllActive 的协作', () async {
        await dao.upsert(testBook(id: 'disappear'));

        // getAllActive 能找到
        var active = await dao.getAllActive();
        expect(active.any((b) => b.id == 'disappear'), isTrue);

        // 软删除后 getAllActive 找不到
        await dao.softDelete('disappear');
        active = await dao.getAllActive();
        expect(active.any((b) => b.id == 'disappear'), isFalse);

        // 但 getById 仍然能找到
        final entry = await dao.getById('disappear');
        expect(entry, isNotNull);
      });
    });
  });
}
