/// CrudMixin 单元测试
///
/// 通过 BookDao 测试 CrudMixin 提供的通用 CRUD 操作。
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

  group('CrudMixin', () {
    group('getById', () {
      test('应返回匹配的行', () async {
        await dao.upsert(testBook(id: 'book-1', title: '找到我'));

        final result = await dao.getById('book-1');

        expect(result, isNotNull);
        expect(result!.id, 'book-1');
        expect(result.title, '找到我');
      });

      test('不存在的 ID 应返回 null', () async {
        final result = await dao.getById('nonexistent');
        expect(result, isNull);
      });
    });

    group('getAll', () {
      test('空表应返回空列表', () async {
        final result = await dao.getAll();
        expect(result, isEmpty);
      });

      test('应按 updatedAt 倒序排列', () async {
        final earlier = DateTime(2024, 1, 1);
        final later = DateTime(2024, 6, 1);

        await dao.upsert(
          testBook(
            id: 'old-book',
            title: '旧书',
            updatedAt: earlier,
            createdAt: earlier,
          ),
        );
        await dao.upsert(
          testBook(
            id: 'new-book',
            title: '新书',
            updatedAt: later,
            createdAt: later,
          ),
        );

        final result = await dao.getAll();

        expect(result, hasLength(2));
        expect(result.first.id, 'new-book');
        expect(result.last.id, 'old-book');
      });
    });

    group('watchAll', () {
      test('应在数据变化时发出新事件', () async {
        final stream = dao.watchAll();

        // 初始状态为空
        expect(await stream.first, isEmpty);

        // 插入数据后应发出新值
        await dao.upsert(testBook());
        final result = await stream.first;
        expect(result, hasLength(1));
      });
    });

    group('upsert', () {
      test('应成功插入新行', () async {
        await dao.upsert(testBook(id: 'new-book', title: '新书'));

        final result = await dao.getById('new-book');
        expect(result, isNotNull);
        expect(result!.title, '新书');
      });

      test('冲突时应更新已有行', () async {
        final now = DateTime.now();
        await dao.upsert(
          testBook(
            id: 'conflict',
            title: '原标题',
            createdAt: now,
            updatedAt: now,
          ),
        );

        // 用相同 ID 再次插入
        await dao.upsert(
          testBook(
            id: 'conflict',
            title: '新标题',
            createdAt: now,
            updatedAt: now,
          ),
        );

        final result = await dao.getById('conflict');
        expect(result!.title, '新标题');

        // 只有一行数据
        final all = await dao.getAll();
        expect(all, hasLength(1));
      });
    });

    group('replaceEntry', () {
      test('应全量替换已有行', () async {
        await dao.upsert(testBook(id: 'replace-me', title: '原标题'));

        final original = await dao.getById('replace-me');
        expect(original, isNotNull);

        final updated = BookEntry(
          id: original!.id,
          title: '替换后的标题',
          author: original.author,
          coverUrl: original.coverUrl,
          format: original.format,
          language: original.language,
          category: original.category,
          totalChapters: original.totalChapters,
          filePath: original.filePath,
          fileSize: original.fileSize,
          description: original.description,
          publisher: original.publisher,
          isbn: original.isbn,
          publishedDate: original.publishedDate,
          aiIndexStatus: original.aiIndexStatus,
          createdAt: original.createdAt,
          updatedAt: DateTime.now(),
          needsSync: true,
        );
        final success = await dao.replaceEntry(updated);

        expect(success, isTrue);
        final result = await dao.getById('replace-me');
        expect(result!.title, '替换后的标题');
      });
    });

    group('hardDeleteById', () {
      test('应物理删除行', () async {
        await dao.upsert(testBook(id: 'delete-me'));

        final deletedCount = await dao.hardDeleteById('delete-me');

        expect(deletedCount, 1);
        expect(await dao.getById('delete-me'), isNull);
      });

      test('不存在的 ID 应返回 0', () async {
        final deletedCount = await dao.hardDeleteById('nonexistent');
        expect(deletedCount, 0);
      });
    });
  });
}
