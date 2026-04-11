/// ImportService MOBI/AZW3 导入单元测试
///
/// 验证 MOBI/AZW3 书籍导入后数据库中的数据正确性。
/// AZW3 成功解析时复用 EPUB 入库逻辑，验证格式标记和章节写入。
/// MOBI 暂不支持直接解析，验证格式共存和识别能力。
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

  group('AZW3 导入 — 数据库写入验证', () {
    test('AZW3 书籍应以 format=azw3 写入 Books 表', () async {
      final now = DateTime.now();
      final companion = BooksCompanion.insert(
        id: 'azw3-book-1',
        title: '测试 AZW3 书籍',
        author: Value('测试作者'),
        format: 'azw3',
        filePath: '/test/books/azw3-book-1.azw3',
        fileSize: Value(2048000),
        totalChapters: Value(5),
        createdAt: now,
        updatedAt: now,
      );

      await bookDao.upsert(companion);

      final saved = await bookDao.getById('azw3-book-1');
      expect(saved, isNotNull);
      expect(saved!.format, 'azw3');
      expect(saved.title, '测试 AZW3 书籍');
      expect(saved.author, '测试作者');
      expect(saved.filePath, '/test/books/azw3-book-1.azw3');
      expect(saved.fileSize, 2048000);
      expect(saved.totalChapters, 5);
    });

    test('AZW3 成功导入应包含章节数据', () async {
      final now = DateTime.now();

      // 先创建书籍
      await bookDao.upsert(
        BooksCompanion.insert(
          id: 'azw3-chapters-1',
          title: '有章节的 AZW3',
          format: 'azw3',
          filePath: '/test/books/azw3-chapters-1.azw3',
          totalChapters: Value(3),
          createdAt: now,
          updatedAt: now,
        ),
      );

      // 写入章节（模拟导入流程）
      await chapterDao.insertChapters([
        BookChaptersCompanion.insert(
          id: 'azw3-ch-1',
          bookId: 'azw3-chapters-1',
          chapterIndex: 0,
          title: '第一章',
          wordCount: Value(1200),
          createdAt: now,
          updatedAt: now,
        ),
        BookChaptersCompanion.insert(
          id: 'azw3-ch-2',
          bookId: 'azw3-chapters-1',
          chapterIndex: 1,
          title: '第二章',
          wordCount: Value(1500),
          createdAt: now,
          updatedAt: now,
        ),
        BookChaptersCompanion.insert(
          id: 'azw3-ch-3',
          bookId: 'azw3-chapters-1',
          chapterIndex: 2,
          title: '第三章',
          wordCount: Value(1800),
          createdAt: now,
          updatedAt: now,
        ),
      ]);

      final chapters = await chapterDao.getChaptersByBookId('azw3-chapters-1');
      expect(chapters, hasLength(3));
      expect(chapters[0].title, '第一章');
      expect(chapters[1].title, '第二章');
      expect(chapters[2].title, '第三章');
    });

    test('AZW3 书籍应设置 needsSync 为 true', () async {
      final now = DateTime.now();
      await bookDao.upsert(
        BooksCompanion.insert(
          id: 'azw3-sync-1',
          title: '需同步 AZW3',
          format: 'azw3',
          filePath: '/test/books/azw3-sync-1.azw3',
          createdAt: now,
          updatedAt: now,
        ),
      );

      final saved = await bookDao.getById('azw3-sync-1');
      expect(saved, isNotNull);
      expect(saved!.needsSync, true);
    });

    test('AZW3 书籍可以保存封面路径', () async {
      final now = DateTime.now();
      await bookDao.upsert(
        BooksCompanion.insert(
          id: 'azw3-cover-1',
          title: '有封面的 AZW3',
          format: 'azw3',
          filePath: '/test/books/azw3-cover-1.azw3',
          coverUrl: Value('/test/books/azw3-cover-1_cover.jpg'),
          createdAt: now,
          updatedAt: now,
        ),
      );

      final saved = await bookDao.getById('azw3-cover-1');
      expect(saved, isNotNull);
      expect(saved!.coverUrl, '/test/books/azw3-cover-1_cover.jpg');
    });
  });

  group('MOBI/AZW3 格式与其他格式共存', () {
    test('MOBI/AZW3 应能与 EPUB、TXT、PDF 共存于同一数据库', () async {
      final now = DateTime.now();

      // 导入各种格式
      await bookDao.upsert(
        testBook(id: 'epub-1', title: 'EPUB 书', format: 'epub'),
      );
      await bookDao.upsert(
        testBook(id: 'txt-1', title: 'TXT 书', format: 'txt'),
      );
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
      await bookDao.upsert(
        BooksCompanion.insert(
          id: 'mobi-1',
          title: 'MOBI 书',
          format: 'mobi',
          filePath: '/test/books/mobi-1.mobi',
          createdAt: now,
          updatedAt: now,
        ),
      );
      await bookDao.upsert(
        BooksCompanion.insert(
          id: 'azw3-1',
          title: 'AZW3 书',
          format: 'azw3',
          filePath: '/test/books/azw3-1.azw3',
          createdAt: now,
          updatedAt: now,
        ),
      );

      final allBooks = await bookDao.getAllActive();
      expect(allBooks, hasLength(5));

      final formats = allBooks.map((b) => b.format).toSet();
      expect(formats, containsAll(['epub', 'txt', 'pdf', 'mobi', 'azw3']));
    });

    test('AZW3 书籍可通过 format 字段被识别', () async {
      final now = DateTime.now();

      await bookDao.upsert(
        testBook(id: 'epub-2', title: 'EPUB', format: 'epub'),
      );
      await bookDao.upsert(
        BooksCompanion.insert(
          id: 'azw3-2',
          title: 'AZW3',
          format: 'azw3',
          filePath: '/test/books/azw3-2.azw3',
          createdAt: now,
          updatedAt: now,
        ),
      );

      final allBooks = await bookDao.getAllActive();
      final azw3Books = allBooks.where((b) => b.format == 'azw3').toList();
      expect(azw3Books, hasLength(1));
      expect(azw3Books.first.id, 'azw3-2');
    });
  });

  group('AZW3 阅读进度存储验证', () {
    test('AZW3 进度应使用 currentChapter 存储章节索引', () async {
      final now = DateTime.now();

      await bookDao.upsert(
        BooksCompanion.insert(
          id: 'azw3-progress-1',
          title: '进度测试 AZW3',
          format: 'azw3',
          filePath: '/test/books/progress.azw3',
          totalChapters: Value(10),
          createdAt: now,
          updatedAt: now,
        ),
      );

      final progressCompanion = ReadingProgressEntriesCompanion.insert(
        id: 'progress-azw3-1',
        bookId: 'azw3-progress-1',
        currentChapter: Value(3),
        currentPosition: Value(0.35),
        lastReadAt: now,
        createdAt: now,
        updatedAt: now,
      );

      await db
          .into(db.readingProgressEntries)
          .insertOnConflictUpdate(progressCompanion);

      final progress = await (db.select(
        db.readingProgressEntries,
      )..where((p) => p.bookId.equals('azw3-progress-1'))).getSingleOrNull();

      expect(progress, isNotNull);
      expect(progress!.currentChapter, 3);
      expect(progress.currentPosition, closeTo(0.35, 0.01));
    });

    test('AZW3 进度应支持更新章节位置', () async {
      final now = DateTime.now();

      await bookDao.upsert(
        BooksCompanion.insert(
          id: 'azw3-update-1',
          title: '更新进度 AZW3',
          format: 'azw3',
          filePath: '/test/books/update.azw3',
          createdAt: now,
          updatedAt: now,
        ),
      );

      // 初始进度
      await db
          .into(db.readingProgressEntries)
          .insertOnConflictUpdate(
            ReadingProgressEntriesCompanion.insert(
              id: 'progress-azw3-update',
              bookId: 'azw3-update-1',
              currentChapter: Value(1),
              currentPosition: Value(0.1),
              lastReadAt: now,
              createdAt: now,
              updatedAt: now,
            ),
          );

      // 更新进度到第 5 章
      await (db.update(
        db.readingProgressEntries,
      )..where((p) => p.bookId.equals('azw3-update-1'))).write(
        ReadingProgressEntriesCompanion(
          currentChapter: Value(5),
          currentPosition: Value(0.55),
          updatedAt: Value(DateTime.now()),
        ),
      );

      final updated = await (db.select(
        db.readingProgressEntries,
      )..where((p) => p.bookId.equals('azw3-update-1'))).getSingleOrNull();

      expect(updated, isNotNull);
      expect(updated!.currentChapter, 5);
      expect(updated.currentPosition, closeTo(0.55, 0.01));
    });
  });
}
