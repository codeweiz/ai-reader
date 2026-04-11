/// ImportService PDF 导入单元测试
///
/// 验证 PDF 书籍导入后数据库中的数据正确性。
/// 由于 ImportService.importFromPath 依赖真实文件系统和 path_provider，
/// 这里通过内存数据库直接验证 PDF 导入的数据库写入逻辑。
import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:flutter_test/flutter_test.dart';

import 'package:ai_reader/database/database.dart';
import 'package:ai_reader/database/daos/book_dao.dart';
import 'package:ai_reader/database/daos/book_chapter_dao.dart';

import '../database/engine/test_helpers.dart';

void main() {
  late AppDatabase db;
  late BookDao bookDao;
  late BookChapterDao chapterDao;

  setUp(() {
    db = createTestDatabase();
    bookDao = BookDao(db);
    chapterDao = BookChapterDao(db);
  });

  tearDown(() async {
    await db.close();
  });

  group('PDF 导入 — 数据库写入验证', () {
    test('PDF 书籍应以 format=pdf 写入 Books 表', () async {
      final now = DateTime.now();
      final companion = BooksCompanion.insert(
        id: 'pdf-book-1',
        title: '测试 PDF 文档',
        format: 'pdf',
        filePath: '/test/books/pdf-book-1.pdf',
        fileSize: Value(1024000),
        createdAt: now,
        updatedAt: now,
      );

      await bookDao.upsert(companion);

      final saved = await bookDao.getById('pdf-book-1');
      expect(saved, isNotNull);
      expect(saved!.format, 'pdf');
      expect(saved.title, '测试 PDF 文档');
      expect(saved.filePath, '/test/books/pdf-book-1.pdf');
      expect(saved.fileSize, 1024000);
    });

    test('PDF 导入不应写入章节数据', () async {
      final now = DateTime.now();
      await bookDao.upsert(
        BooksCompanion.insert(
          id: 'pdf-book-2',
          title: '无章节 PDF',
          format: 'pdf',
          filePath: '/test/books/pdf-book-2.pdf',
          createdAt: now,
          updatedAt: now,
        ),
      );

      // PDF 没有章节概念，不应有章节记录
      final chapters = await chapterDao.getChaptersByBookId('pdf-book-2');
      expect(chapters, isEmpty);
    });

    test('PDF 书籍默认 totalChapters 应为 0', () async {
      final now = DateTime.now();
      await bookDao.upsert(
        BooksCompanion.insert(
          id: 'pdf-book-3',
          title: 'PDF 无章节',
          format: 'pdf',
          filePath: '/test/books/pdf-book-3.pdf',
          createdAt: now,
          updatedAt: now,
        ),
      );

      final saved = await bookDao.getById('pdf-book-3');
      expect(saved, isNotNull);
      expect(saved!.totalChapters, 0);
    });

    test('PDF 书籍应设置 needsSync 为 true', () async {
      final now = DateTime.now();
      await bookDao.upsert(
        BooksCompanion.insert(
          id: 'pdf-book-4',
          title: '需同步 PDF',
          format: 'pdf',
          filePath: '/test/books/pdf-book-4.pdf',
          createdAt: now,
          updatedAt: now,
        ),
      );

      final saved = await bookDao.getById('pdf-book-4');
      expect(saved, isNotNull);
      expect(saved!.needsSync, true);
    });

    test('PDF 书籍与 EPUB 和 TXT 应能共存于同一数据库', () async {
      final now = DateTime.now();

      // 导入 EPUB
      await bookDao.upsert(
        testBook(id: 'epub-1', title: 'EPUB 书', format: 'epub'),
      );
      // 导入 TXT
      await bookDao.upsert(
        testBook(id: 'txt-1', title: 'TXT 书', format: 'txt'),
      );
      // 导入 PDF
      await bookDao.upsert(
        BooksCompanion.insert(
          id: 'pdf-1',
          title: 'PDF 书',
          format: 'pdf',
          filePath: '/test/books/pdf-1.pdf',
          createdAt: now,
          updatedAt: now,
        ),
      );

      final allBooks = await bookDao.getAllActive();
      expect(allBooks, hasLength(3));

      final formats = allBooks.map((b) => b.format).toSet();
      expect(formats, containsAll(['epub', 'txt', 'pdf']));
    });

    test('PDF 书籍可通过 format 字段被识别', () async {
      final now = DateTime.now();

      await bookDao.upsert(
        testBook(id: 'epub-2', title: 'EPUB', format: 'epub'),
      );
      await bookDao.upsert(
        BooksCompanion.insert(
          id: 'pdf-5',
          title: 'PDF',
          format: 'pdf',
          filePath: '/test/books/pdf-5.pdf',
          createdAt: now,
          updatedAt: now,
        ),
      );

      final allBooks = await bookDao.getAllActive();
      final pdfBooks = allBooks.where((b) => b.format == 'pdf').toList();
      expect(pdfBooks, hasLength(1));
      expect(pdfBooks.first.id, 'pdf-5');
    });
  });

  group('PDF 阅读进度存储验证', () {
    test('PDF 进度应使用 currentChapter 存储当前页码', () async {
      final now = DateTime.now();

      // 先创建书籍
      await bookDao.upsert(
        BooksCompanion.insert(
          id: 'pdf-progress-1',
          title: '进度测试 PDF',
          format: 'pdf',
          filePath: '/test/books/progress.pdf',
          createdAt: now,
          updatedAt: now,
        ),
      );

      // 写入阅读进度 — currentChapter 存储 PDF 当前页码
      final progressCompanion = ReadingProgressEntriesCompanion.insert(
        id: 'progress-1',
        bookId: 'pdf-progress-1',
        currentChapter: Value(42), // 第 42 页
        currentPosition: Value(42.0 / 100.0), // 42/100 页
        lastReadAt: now,
        createdAt: now,
        updatedAt: now,
      );

      await db
          .into(db.readingProgressEntries)
          .insertOnConflictUpdate(progressCompanion);

      // 验证进度读取
      final progress = await (db.select(
        db.readingProgressEntries,
      )..where((p) => p.bookId.equals('pdf-progress-1'))).getSingleOrNull();

      expect(progress, isNotNull);
      expect(progress!.currentChapter, 42);
      expect(progress.currentPosition, closeTo(0.42, 0.01));
    });

    test('PDF 进度应支持更新页码', () async {
      final now = DateTime.now();

      await bookDao.upsert(
        BooksCompanion.insert(
          id: 'pdf-update-1',
          title: '更新进度 PDF',
          format: 'pdf',
          filePath: '/test/books/update.pdf',
          createdAt: now,
          updatedAt: now,
        ),
      );

      // 初始进度
      await db
          .into(db.readingProgressEntries)
          .insertOnConflictUpdate(
            ReadingProgressEntriesCompanion.insert(
              id: 'progress-update-1',
              bookId: 'pdf-update-1',
              currentChapter: Value(10),
              currentPosition: Value(0.1),
              lastReadAt: now,
              createdAt: now,
              updatedAt: now,
            ),
          );

      // 更新进度到第 50 页
      await (db.update(
        db.readingProgressEntries,
      )..where((p) => p.bookId.equals('pdf-update-1'))).write(
        ReadingProgressEntriesCompanion(
          currentChapter: Value(50),
          currentPosition: Value(0.5),
          updatedAt: Value(DateTime.now()),
        ),
      );

      final updated = await (db.select(
        db.readingProgressEntries,
      )..where((p) => p.bookId.equals('pdf-update-1'))).getSingleOrNull();

      expect(updated, isNotNull);
      expect(updated!.currentChapter, 50);
      expect(updated.currentPosition, closeTo(0.5, 0.01));
    });
  });
}
