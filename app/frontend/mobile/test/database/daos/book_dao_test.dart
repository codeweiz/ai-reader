/// BookDao 单元测试
///
/// 使用 NativeDatabase.memory() 内存数据库测试所有 DAO 方法。
/// 每个测试用例独立创建数据库实例，确保测试隔离。
///
/// BookDao 已重构为引擎模式，旧 API 映射如下：
/// - getAllBooks() → getAllActive()
/// - watchAllBooks() → watchAllActive()
/// - getBookById(id) → getById(id)
/// - insertBook(companion) → upsert(companion)
/// - updateBook(entry) → replaceEntry(entry)
/// - deleteBook(id) → softDelete(id)（从硬删除改为软删除）
/// - getUnsyncedBooks() → getUnsynced()
import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:flutter_test/flutter_test.dart';

import 'package:ai_reader/database/database.dart';
import 'package:ai_reader/database/daos/book_dao.dart';

import '../engine/test_helpers.dart';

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

  group('BookDao', () {
    test('插入书籍后应能查询到', () async {
      await dao.upsert(testBook());

      final books = await dao.getAllActive();

      expect(books, hasLength(1));
      expect(books.first.id, 'test-book-1');
      expect(books.first.title, '测试书籍');
      expect(books.first.author, '测试作者');
      expect(books.first.format, 'epub');
    });

    test('查询所有书籍应按更新时间倒序排列', () async {
      final earlier = DateTime(2024, 1, 1);
      final later = DateTime(2024, 6, 1);

      await dao.upsert(
        testBook(
          id: 'book-old',
          title: '旧书',
          updatedAt: earlier,
          createdAt: earlier,
        ),
      );
      await dao.upsert(
        testBook(
          id: 'book-new',
          title: '新书',
          updatedAt: later,
          createdAt: later,
        ),
      );

      final books = await dao.getAllActive();

      expect(books, hasLength(2));
      expect(books.first.id, 'book-new'); // 新的排在前面
      expect(books.last.id, 'book-old');
    });

    test('按 ID 查询应返回对应书籍', () async {
      await dao.upsert(testBook(id: 'target-book'));

      final book = await dao.getById('target-book');

      expect(book, isNotNull);
      expect(book!.id, 'target-book');
    });

    test('按不存在的 ID 查询应返回 null', () async {
      final book = await dao.getById('nonexistent');

      expect(book, isNull);
    });

    test('更新书籍应生效', () async {
      await dao.upsert(testBook(id: 'update-test'));

      // 获取插入的书籍
      final original = await dao.getById('update-test');
      expect(original, isNotNull);
      expect(original!.title, '测试书籍');

      // 更新书籍标题
      final updated = BookEntry(
        id: original.id,
        title: '更新后的标题',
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
      await dao.replaceEntry(updated);

      final result = await dao.getById('update-test');
      expect(result!.title, '更新后的标题');
    });

    test('软删除书籍后应从 getAllActive 消失', () async {
      await dao.upsert(testBook(id: 'delete-me'));

      // 确认存在
      expect(await dao.getById('delete-me'), isNotNull);

      // 软删除
      final deletedCount = await dao.softDelete('delete-me');
      expect(deletedCount, 1);

      // getAllActive 中消失
      final active = await dao.getAllActive();
      expect(active.any((b) => b.id == 'delete-me'), isFalse);

      // 但 getById 仍能找到（带 deletedAt 标记）
      final entry = await dao.getById('delete-me');
      expect(entry, isNotNull);
      expect(entry!.deletedAt, isNotNull);
    });

    test('软删除不存在的书籍应返回 0', () async {
      final deletedCount = await dao.softDelete('nonexistent');
      expect(deletedCount, 0);
    });

    test('空数据库查询应返回空列表', () async {
      final books = await dao.getAllActive();
      expect(books, isEmpty);
    });

    test('getUnsynced 应只返回需要同步的书籍', () async {
      // 默认 needsSync = true
      await dao.upsert(testBook(id: 'needs-sync'));

      // 插入一个 needsSync = false 的书籍
      await dao.upsert(testBook(id: 'already-synced', needsSync: false));

      final unsynced = await dao.getUnsynced();
      expect(unsynced, hasLength(1));
      expect(unsynced.first.id, 'needs-sync');
    });

    test('按分类查询应返回匹配的书籍', () async {
      await dao.upsert(testBook(id: 'fiction-1', title: '小说一', category: '小说'));
      await dao.upsert(testBook(id: 'tech-1', title: '技术书', category: '技术'));

      final fictionBooks = await dao.getBooksByCategory('小说');
      expect(fictionBooks, hasLength(1));
      expect(fictionBooks.first.id, 'fiction-1');
    });

    test('搜索书籍应按书名模糊匹配', () async {
      await dao.upsert(
        testBook(id: 'book-1', title: 'Flutter 实战指南', author: '张三'),
      );
      await dao.upsert(testBook(id: 'book-2', title: 'Dart 编程', author: '李四'));

      final results = await dao.searchBooks('Flutter');
      expect(results, hasLength(1));
      expect(results.first.title, 'Flutter 实战指南');
    });

    test('搜索书籍应按作者模糊匹配', () async {
      await dao.upsert(
        testBook(id: 'book-1', title: 'Flutter 实战', author: '张三'),
      );
      await dao.upsert(testBook(id: 'book-2', title: 'Dart 入门', author: '李四'));

      final results = await dao.searchBooks('张三');
      expect(results, hasLength(1));
      expect(results.first.author, '张三');
    });

    test('watchAllActive 应在数据变化时发出新事件', () async {
      // 监听流
      final stream = dao.watchAllActive();

      // 验证初始状态为空
      expect(await stream.first, isEmpty);

      // 插入一本书后流应发出新值
      await dao.upsert(testBook());
      final booksAfterInsert = await stream.first;
      expect(booksAfterInsert, hasLength(1));
    });

    test('upsert 冲突时应更新已有记录', () async {
      final now = DateTime.now();
      await dao.upsert(
        testBook(
          id: 'conflict-test',
          title: '原始标题',
          createdAt: now,
          updatedAt: now,
        ),
      );

      // 使用相同 ID 再次插入（冲突更新）
      await dao.upsert(
        BooksCompanion.insert(
          id: 'conflict-test',
          title: '更新后的标题',
          format: 'epub',
          filePath: '/path/to/book.epub',
          createdAt: now,
          updatedAt: DateTime.now(),
        ),
      );

      final book = await dao.getById('conflict-test');
      expect(book!.title, '更新后的标题');
    });

    test('新插入的书籍默认字段值应正确', () async {
      await dao.upsert(testBook());

      final book = (await dao.getAllActive()).first;
      expect(book.totalChapters, 0);
      expect(book.fileSize, 0);
      expect(book.aiIndexStatus, 'pending');
      expect(book.needsSync, true);
    });

    test('getDistinctCategories 应返回去重的分类列表', () async {
      await dao.upsert(testBook(id: 'b1', category: '小说'));
      await dao.upsert(testBook(id: 'b2', category: '技术'));
      await dao.upsert(testBook(id: 'b3', category: '小说')); // 重复分类
      await dao.upsert(testBook(id: 'b4')); // 无分类

      final categories = await dao.getDistinctCategories();

      expect(categories, hasLength(2));
      expect(categories, contains('小说'));
      expect(categories, contains('技术'));
    });

    test('getDistinctCategories 应按字母排序', () async {
      await dao.upsert(testBook(id: 'b1', category: '哲学'));
      await dao.upsert(testBook(id: 'b2', category: '技术'));
      await dao.upsert(testBook(id: 'b3', category: '小说'));

      final categories = await dao.getDistinctCategories();

      // 中文按 Unicode 排序
      expect(categories, orderedEquals(['哲学', '小说', '技术']));
    });

    test('getDistinctCategories 空数据库应返回空列表', () async {
      final categories = await dao.getDistinctCategories();
      expect(categories, isEmpty);
    });

    test('getDistinctCategories 应排除软删除的书籍分类', () async {
      await dao.upsert(testBook(id: 'b1', category: '小说'));
      await dao.upsert(testBook(id: 'b2', category: '技术'));
      await dao.softDelete('b2');

      final categories = await dao.getDistinctCategories();

      expect(categories, hasLength(1));
      expect(categories.first, '小说');
    });

    test('watchBooksByCategory null 分类应返回全部活跃书籍', () async {
      await dao.upsert(testBook(id: 'b1', category: '小说'));
      await dao.upsert(testBook(id: 'b2', category: '技术'));

      final books = await dao.watchBooksByCategory(null).first;

      expect(books, hasLength(2));
    });

    test('watchBooksByCategory 指定分类应只返回匹配书籍', () async {
      await dao.upsert(testBook(id: 'b1', category: '小说'));
      await dao.upsert(testBook(id: 'b2', category: '技术'));
      await dao.upsert(testBook(id: 'b3', category: '小说'));

      final books = await dao.watchBooksByCategory('小说').first;

      expect(books, hasLength(2));
      expect(books.every((b) => b.category == '小说'), isTrue);
    });

    test('watchBooksByCategory 应排除软删除的书籍', () async {
      await dao.upsert(testBook(id: 'b1', category: '小说'));
      await dao.upsert(testBook(id: 'b2', category: '小说'));
      await dao.softDelete('b2');

      final books = await dao.watchBooksByCategory('小说').first;

      expect(books, hasLength(1));
      expect(books.first.id, 'b1');
    });
  });
}
