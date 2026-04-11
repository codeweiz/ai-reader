/// BookService 单元测试
///
/// 使用内存数据库测试书籍导入、删除和搜索逻辑。
import 'package:flutter_test/flutter_test.dart';

import 'package:ai_reader/database/database.dart';
import 'package:ai_reader/database/daos/book_dao.dart';
import 'package:ai_reader/database/daos/book_chapter_dao.dart';
import 'package:ai_reader/services/book_service.dart';

import '../database/engine/test_helpers.dart';

void main() {
  late AppDatabase db;
  late BookDao bookDao;
  late BookChapterDao chapterDao;
  late BookService service;

  setUp(() {
    db = createTestDatabase();
    bookDao = BookDao(db);
    chapterDao = BookChapterDao(db);
    service = BookService(bookDao: bookDao, bookChapterDao: chapterDao);
  });

  tearDown(() async {
    await db.close();
  });

  group('BookService', () {
    test('importBook 应同时写入书籍和章节', () async {
      final book = testBook(id: 'book-1', title: '测试书');
      final chapters = [
        testBookChapter(id: 'ch-1', bookId: 'book-1', chapterIndex: 0),
        testBookChapter(id: 'ch-2', bookId: 'book-1', chapterIndex: 1),
      ];

      await service.importBook(book, chapters);

      final savedBook = await bookDao.getById('book-1');
      expect(savedBook, isNotNull);
      expect(savedBook!.title, '测试书');

      final savedChapters = await chapterDao.getChaptersByBookId('book-1');
      expect(savedChapters, hasLength(2));
    });

    test('importBook 无章节时应只写入书籍', () async {
      await service.importBook(testBook(id: 'book-1'), []);

      final savedBook = await bookDao.getById('book-1');
      expect(savedBook, isNotNull);

      final savedChapters = await chapterDao.getChaptersByBookId('book-1');
      expect(savedChapters, isEmpty);
    });

    test('getBookById 应返回对应书籍', () async {
      await bookDao.upsert(testBook(id: 'book-1'));

      final result = await service.getBookById('book-1');
      expect(result, isNotNull);
      expect(result!.id, 'book-1');
    });

    test('getBookById 查询不存在的书籍应返回 null', () async {
      final result = await service.getBookById('nonexistent');
      expect(result, isNull);
    });

    test('deleteBook 应软删除书籍并硬删除章节', () async {
      await service.importBook(testBook(id: 'book-1'), [
        testBookChapter(id: 'ch-1', bookId: 'book-1'),
        testBookChapter(id: 'ch-2', bookId: 'book-1'),
      ]);

      await service.deleteBook('book-1');

      // 书籍被软删除（getById 仍能找到，但 deletedAt 不为 null）
      final deletedBook = await bookDao.getById('book-1');
      expect(deletedBook, isNotNull);
      expect(deletedBook!.deletedAt, isNotNull);

      // 章节被硬删除
      final chapters = await chapterDao.getChaptersByBookId('book-1');
      expect(chapters, isEmpty);
    });

    test('searchBooks 应按关键词搜索书籍', () async {
      await bookDao.upsert(testBook(id: 'b-1', title: 'Flutter 实战'));
      await bookDao.upsert(testBook(id: 'b-2', title: 'Dart 入门'));

      final results = await service.searchBooks('Flutter');

      expect(results, hasLength(1));
      expect(results.first.title, 'Flutter 实战');
    });
  });
}
