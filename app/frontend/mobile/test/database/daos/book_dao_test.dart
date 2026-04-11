/// BookDao 单元测试
///
/// 使用 NativeDatabase.memory() 内存数据库测试所有 DAO 方法。
/// 每个测试用例独立创建数据库实例，确保测试隔离。
import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:ai_reader/database/database.dart';
import 'package:ai_reader/database/daos/book_dao.dart';

void main() {
  late AppDatabase db;
  late BookDao dao;

  setUp(() {
    // 每个测试使用独立的内存数据库
    db = AppDatabase(NativeDatabase.memory());
    dao = BookDao(db);
  });

  tearDown(() async {
    await db.close();
  });

  /// 创建测试用书籍 Companion
  BooksCompanion createTestBook({
    String id = 'test-book-1',
    String title = '测试书籍',
    String? author = '测试作者',
    String format = 'epub',
    String filePath = '/path/to/book.epub',
    String? category,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    final now = DateTime.now();
    return BooksCompanion.insert(
      id: id,
      title: title,
      author: Value(author),
      format: format,
      filePath: filePath,
      category: Value(category),
      createdAt: createdAt ?? now,
      updatedAt: updatedAt ?? now,
    );
  }

  group('BookDao', () {
    test('插入书籍后应能查询到', () async {
      await dao.insertBook(createTestBook());

      final books = await dao.getAllBooks();

      expect(books, hasLength(1));
      expect(books.first.id, 'test-book-1');
      expect(books.first.title, '测试书籍');
      expect(books.first.author, '测试作者');
      expect(books.first.format, 'epub');
    });

    test('查询所有书籍应按更新时间倒序排列', () async {
      final earlier = DateTime(2024, 1, 1);
      final later = DateTime(2024, 6, 1);

      await dao.insertBook(
        createTestBook(
          id: 'book-old',
          title: '旧书',
          updatedAt: earlier,
          createdAt: earlier,
        ),
      );
      await dao.insertBook(
        createTestBook(
          id: 'book-new',
          title: '新书',
          updatedAt: later,
          createdAt: later,
        ),
      );

      final books = await dao.getAllBooks();

      expect(books, hasLength(2));
      expect(books.first.id, 'book-new'); // 新的排在前面
      expect(books.last.id, 'book-old');
    });

    test('按 ID 查询应返回对应书籍', () async {
      await dao.insertBook(createTestBook(id: 'target-book'));

      final book = await dao.getBookById('target-book');

      expect(book, isNotNull);
      expect(book!.id, 'target-book');
    });

    test('按不存在的 ID 查询应返回 null', () async {
      final book = await dao.getBookById('nonexistent');

      expect(book, isNull);
    });

    test('更新书籍应生效', () async {
      await dao.insertBook(createTestBook(id: 'update-test'));

      // 获取插入的书籍
      final original = await dao.getBookById('update-test');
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
        aiIndexStatus: original.aiIndexStatus,
        createdAt: original.createdAt,
        updatedAt: DateTime.now(),
        needsSync: true,
      );
      await dao.updateBook(updated);

      final result = await dao.getBookById('update-test');
      expect(result!.title, '更新后的标题');
    });

    test('删除书籍应生效', () async {
      await dao.insertBook(createTestBook(id: 'delete-me'));

      // 确认存在
      expect(await dao.getBookById('delete-me'), isNotNull);

      // 删除
      final deletedCount = await dao.deleteBook('delete-me');
      expect(deletedCount, 1);

      // 确认已删除
      expect(await dao.getBookById('delete-me'), isNull);
    });

    test('删除不存在的书籍应返回 0', () async {
      final deletedCount = await dao.deleteBook('nonexistent');
      expect(deletedCount, 0);
    });

    test('空数据库查询应返回空列表', () async {
      final books = await dao.getAllBooks();
      expect(books, isEmpty);
    });

    test('getUnsyncedBooks 应只返回需要同步的书籍', () async {
      // 默认 needsSync = true
      await dao.insertBook(createTestBook(id: 'needs-sync'));

      // 手动插入一个 needsSync = false 的书籍
      await dao.insertBook(createTestBook(id: 'already-synced'));
      final synced = await dao.getBookById('already-synced');
      final syncedEntry = BookEntry(
        id: synced!.id,
        title: synced.title,
        author: synced.author,
        coverUrl: synced.coverUrl,
        format: synced.format,
        language: synced.language,
        category: synced.category,
        totalChapters: synced.totalChapters,
        filePath: synced.filePath,
        fileSize: synced.fileSize,
        aiIndexStatus: synced.aiIndexStatus,
        createdAt: synced.createdAt,
        updatedAt: synced.updatedAt,
        needsSync: false,
      );
      await dao.updateBook(syncedEntry);

      final unsynced = await dao.getUnsyncedBooks();
      expect(unsynced, hasLength(1));
      expect(unsynced.first.id, 'needs-sync');
    });

    test('按分类查询应返回匹配的书籍', () async {
      await dao.insertBook(
        createTestBook(id: 'fiction-1', title: '小说一', category: '小说'),
      );
      await dao.insertBook(
        createTestBook(id: 'tech-1', title: '技术书', category: '技术'),
      );

      final fictionBooks = await dao.getBooksByCategory('小说');
      expect(fictionBooks, hasLength(1));
      expect(fictionBooks.first.id, 'fiction-1');
    });

    test('搜索书籍应按书名模糊匹配', () async {
      await dao.insertBook(
        createTestBook(id: 'book-1', title: 'Flutter 实战指南', author: '张三'),
      );
      await dao.insertBook(
        createTestBook(id: 'book-2', title: 'Dart 编程', author: '李四'),
      );

      final results = await dao.searchBooks('Flutter');
      expect(results, hasLength(1));
      expect(results.first.title, 'Flutter 实战指南');
    });

    test('搜索书籍应按作者模糊匹配', () async {
      await dao.insertBook(
        createTestBook(id: 'book-1', title: 'Flutter 实战', author: '张三'),
      );
      await dao.insertBook(
        createTestBook(id: 'book-2', title: 'Dart 入门', author: '李四'),
      );

      final results = await dao.searchBooks('张三');
      expect(results, hasLength(1));
      expect(results.first.author, '张三');
    });

    test('watchAllBooks 应在数据变化时发出新事件', () async {
      // 监听流
      final stream = dao.watchAllBooks();

      // 验证初始状态为空
      expect(await stream.first, isEmpty);

      // 插入一本书后流应发出新值
      await dao.insertBook(createTestBook());
      final booksAfterInsert = await stream.first;
      expect(booksAfterInsert, hasLength(1));
    });

    test('insertBook 冲突时应更新已有记录', () async {
      final now = DateTime.now();
      await dao.insertBook(
        createTestBook(
          id: 'conflict-test',
          title: '原始标题',
          createdAt: now,
          updatedAt: now,
        ),
      );

      // 使用相同 ID 再次插入（冲突更新）
      await dao.insertBook(
        BooksCompanion.insert(
          id: 'conflict-test',
          title: '更新后的标题',
          format: 'epub',
          filePath: '/path/to/book.epub',
          createdAt: now,
          updatedAt: DateTime.now(),
        ),
      );

      final book = await dao.getBookById('conflict-test');
      expect(book!.title, '更新后的标题');
    });

    test('新插入的书籍默认字段值应正确', () async {
      await dao.insertBook(createTestBook());

      final book = (await dao.getAllBooks()).first;
      expect(book.totalChapters, 0);
      expect(book.fileSize, 0);
      expect(book.aiIndexStatus, 'pending');
      expect(book.needsSync, true);
    });
  });
}
