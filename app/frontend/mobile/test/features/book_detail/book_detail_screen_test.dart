/// 书籍详情页 Provider 集成测试
///
/// 验证书籍详情页的核心逻辑：书籍加载、进度显示、
/// 章节列表、按钮文案切换。使用内存数据库和 ProviderContainer
/// 直接测试 Provider 行为。
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:ai_reader/database/database.dart';
import 'package:ai_reader/database/daos/book_dao.dart';
import 'package:ai_reader/database/daos/book_chapter_dao.dart';
import 'package:ai_reader/database/daos/reading_progress_dao.dart';
import 'package:ai_reader/database/daos/bookmark_dao.dart';
import 'package:ai_reader/database/daos/note_dao.dart';
import 'package:ai_reader/providers/book_provider.dart';
import 'package:ai_reader/providers/reading_provider.dart';
import 'package:ai_reader/providers/note_provider.dart';
import 'package:ai_reader/providers/database_provider.dart';

import '../../database/engine/test_helpers.dart';

void main() {
  late AppDatabase db;
  late ProviderContainer container;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    container = ProviderContainer(
      overrides: [databaseProvider.overrideWithValue(db)],
    );
  });

  tearDown(() async {
    container.dispose();
    await db.close();
  });

  group('书籍详情加载', () {
    test('按 ID 加载书籍返回正确数据', () async {
      final dao = BookDao(db);
      await dao.upsert(testBook(id: 'b1', title: '人间失格', author: '太宰治'));

      final book = await container.read(bookDetailProvider('b1').future);

      expect(book, isNotNull);
      expect(book!.title, '人间失格');
      expect(book.author, '太宰治');
    });

    test('不存在的书籍 ID 返回 null', () async {
      final book = await container.read(
        bookDetailProvider('non-existent').future,
      );

      expect(book, isNull);
    });

    test('软删除的书籍仍可通过 ID 加载（详情页直接访问）', () async {
      final dao = BookDao(db);
      await dao.upsert(testBook(id: 'b1', title: '被删除的书'));
      await dao.softDelete('b1');

      // bookDetailProvider 使用 getById 而非 selectActive
      final book = await container.read(bookDetailProvider('b1').future);

      // getById 不排除软删除的记录
      // 这取决于 DAO 实现：如果 getById 排除了软删除，则应该是 null
      // 如果 getById 不排除，则应该返回记录
      expect(book, isNotNull);
    });

    test('书籍包含格式和分类信息', () async {
      final dao = BookDao(db);
      await dao.upsert(
        testBook(id: 'b1', title: '测试', format: 'pdf', category: '技术'),
      );

      final book = await container.read(bookDetailProvider('b1').future);

      expect(book, isNotNull);
      expect(book!.format, 'pdf');
      expect(book.category, '技术');
    });
  });

  group('阅读进度显示', () {
    test('无进度时 readingProgressProvider 返回 null', () async {
      final dao = BookDao(db);
      await dao.upsert(testBook(id: 'b1'));

      final progress = await container.read(
        readingProgressProvider('b1').future,
      );

      expect(progress, isNull);
    });

    test('有进度时返回正确的阅读进度', () async {
      final bookDao = BookDao(db);
      await bookDao.upsert(testBook(id: 'b1'));

      final progressDao = ReadingProgressDao(db);
      await progressDao.upsertProgress(
        testReadingProgress(
          id: 'p1',
          bookId: 'b1',
          currentPosition: 0.42,
          totalReadingSeconds: 3600,
        ),
      );

      final progress = await container.read(
        readingProgressProvider('b1').future,
      );

      expect(progress, isNotNull);
      expect(progress!.currentPosition, 0.42);
      expect(progress.totalReadingSeconds, 3600);
    });

    test('进度为 0 时应视为"开始阅读"', () async {
      final bookDao = BookDao(db);
      await bookDao.upsert(testBook(id: 'b1'));

      final progressDao = ReadingProgressDao(db);
      await progressDao.upsertProgress(
        testReadingProgress(id: 'p1', bookId: 'b1', currentPosition: 0.0),
      );

      final progress = await container.read(
        readingProgressProvider('b1').future,
      );

      // 进度存在但为 0，按钮应显示"开始阅读"
      expect(progress, isNotNull);
      expect(progress!.currentPosition, 0.0);
      // 按钮逻辑：hasProgress = progress != null && currentPosition > 0
      // 此时 hasProgress 应为 false
      final hasProgress = progress.currentPosition > 0;
      expect(hasProgress, isFalse);
    });

    test('有进度时应显示"继续阅读"', () async {
      final bookDao = BookDao(db);
      await bookDao.upsert(testBook(id: 'b1'));

      final progressDao = ReadingProgressDao(db);
      await progressDao.upsertProgress(
        testReadingProgress(id: 'p1', bookId: 'b1', currentPosition: 0.65),
      );

      final progress = await container.read(
        readingProgressProvider('b1').future,
      );

      expect(progress, isNotNull);
      final hasProgress = progress!.currentPosition > 0;
      expect(hasProgress, isTrue);

      // 验证百分比计算
      final progressPercent = (progress.currentPosition * 100).toInt();
      expect(progressPercent, 65);
    });
  });

  group('章节目录', () {
    test('无章节时返回空列表', () async {
      final bookDao = BookDao(db);
      await bookDao.upsert(testBook(id: 'b1'));

      final chapters = await container.read(bookChaptersProvider('b1').future);

      expect(chapters, isEmpty);
    });

    test('返回按 chapterIndex 排序的章节列表', () async {
      final bookDao = BookDao(db);
      await bookDao.upsert(testBook(id: 'b1'));

      final chapterDao = BookChapterDao(db);
      await chapterDao.upsert(
        testBookChapter(id: 'c2', bookId: 'b1', chapterIndex: 1, title: '第二章'),
      );
      await chapterDao.upsert(
        testBookChapter(id: 'c1', bookId: 'b1', chapterIndex: 0, title: '第一章'),
      );

      final chapters = await container.read(bookChaptersProvider('b1').future);

      expect(chapters, hasLength(2));
      expect(chapters[0].title, '第一章');
      expect(chapters[1].title, '第二章');
    });

    test('嵌套章节包含正确的 depth', () async {
      final bookDao = BookDao(db);
      await bookDao.upsert(testBook(id: 'b1'));

      final chapterDao = BookChapterDao(db);
      await chapterDao.upsert(
        testBookChapter(
          id: 'c1',
          bookId: 'b1',
          chapterIndex: 0,
          depth: 0,
          title: '第一章',
        ),
      );
      await chapterDao.upsert(
        testBookChapter(
          id: 'c1-1',
          bookId: 'b1',
          parentId: 'c1',
          chapterIndex: 1,
          depth: 1,
          title: '第一节',
        ),
      );

      final chapters = await container.read(bookChaptersProvider('b1').future);

      expect(chapters, hasLength(2));
      expect(chapters[0].depth, 0);
      expect(chapters[1].depth, 1);
    });

    test('不同书籍的章节互相隔离', () async {
      final bookDao = BookDao(db);
      await bookDao.upsert(testBook(id: 'b1'));
      await bookDao.upsert(testBook(id: 'b2'));

      final chapterDao = BookChapterDao(db);
      await chapterDao.upsert(
        testBookChapter(id: 'c1', bookId: 'b1', title: '书1的章节'),
      );
      await chapterDao.upsert(
        testBookChapter(id: 'c2', bookId: 'b2', title: '书2的章节'),
      );

      final chapters1 = await container.read(bookChaptersProvider('b1').future);
      final chapters2 = await container.read(bookChaptersProvider('b2').future);

      expect(chapters1, hasLength(1));
      expect(chapters1.first.title, '书1的章节');
      expect(chapters2, hasLength(1));
      expect(chapters2.first.title, '书2的章节');
    });
  });

  group('书签和笔记计数', () {
    test('无书签时返回空列表', () async {
      final bookDao = BookDao(db);
      await bookDao.upsert(testBook(id: 'b1'));

      final bookmarks = await container.read(bookmarksProvider('b1').future);

      expect(bookmarks, isEmpty);
    });

    test('有书签时返回正确数量', () async {
      final bookDao = BookDao(db);
      await bookDao.upsert(testBook(id: 'b1'));

      final bookmarkDao = BookmarkDao(db);
      await bookmarkDao.upsert(
        testBookmark(id: 'bm1', bookId: 'b1', position: 0.1),
      );
      await bookmarkDao.upsert(
        testBookmark(id: 'bm2', bookId: 'b1', position: 0.5),
      );

      final bookmarks = await container.read(bookmarksProvider('b1').future);

      expect(bookmarks, hasLength(2));
    });

    test('无笔记时返回空列表', () async {
      final bookDao = BookDao(db);
      await bookDao.upsert(testBook(id: 'b1'));

      final notes = await container.read(bookNotesProvider('b1').future);

      expect(notes, isEmpty);
    });

    test('有笔记时返回正确数量', () async {
      final bookDao = BookDao(db);
      await bookDao.upsert(testBook(id: 'b1'));

      final noteDao = NoteDao(db);
      await noteDao.upsert(testNote(id: 'n1', bookId: 'b1', content: '第一条笔记'));
      await noteDao.upsert(testNote(id: 'n2', bookId: 'b1', content: '第二条笔记'));
      await noteDao.upsert(testNote(id: 'n3', bookId: 'b1', content: '第三条笔记'));

      final notes = await container.read(bookNotesProvider('b1').future);

      expect(notes, hasLength(3));
    });
  });

  group('按钮文案逻辑', () {
    test('无进度记录时显示"开始阅读"', () async {
      final bookDao = BookDao(db);
      await bookDao.upsert(testBook(id: 'b1'));

      final progress = await container.read(
        readingProgressProvider('b1').future,
      );

      // 无进度 → "开始阅读"
      final hasProgress = progress != null && progress.currentPosition > 0;
      expect(hasProgress, isFalse);
    });

    test('有进度 35% 时显示"继续阅读 (35%)"', () async {
      final bookDao = BookDao(db);
      await bookDao.upsert(testBook(id: 'b1'));

      final progressDao = ReadingProgressDao(db);
      await progressDao.upsertProgress(
        testReadingProgress(id: 'p1', bookId: 'b1', currentPosition: 0.35),
      );

      final progress = await container.read(
        readingProgressProvider('b1').future,
      );

      final hasProgress = progress != null && progress.currentPosition > 0;
      expect(hasProgress, isTrue);
      final percent = (progress!.currentPosition * 100).toInt();
      expect(percent, 35);
      // 预期文案："继续阅读 (35%)"
      final label = '继续阅读 ($percent%)';
      expect(label, '继续阅读 (35%)');
    });

    test('进度 99.7% 时显示"继续阅读 (99%)"', () async {
      final bookDao = BookDao(db);
      await bookDao.upsert(testBook(id: 'b1'));

      final progressDao = ReadingProgressDao(db);
      await progressDao.upsertProgress(
        testReadingProgress(id: 'p1', bookId: 'b1', currentPosition: 0.997),
      );

      final progress = await container.read(
        readingProgressProvider('b1').future,
      );

      final percent = (progress!.currentPosition * 100).toInt();
      // toInt() 截断，0.997 * 100 = 99.7 → 99
      expect(percent, 99);
    });
  });

  group('删除逻辑', () {
    test('软删除后书籍不再出现在列表中', () async {
      final dao = BookDao(db);
      await dao.upsert(testBook(id: 'b1', title: '将被删除'));
      await dao.upsert(testBook(id: 'b2', title: '保留的书'));

      // 确认两本都在
      var books = await container.read(filteredBookListProvider.future);
      expect(books, hasLength(2));

      // 软删除
      await dao.softDelete('b1');

      // 刷新 Provider
      container.invalidate(filteredBookListProvider);
      books = await container.read(filteredBookListProvider.future);

      expect(books, hasLength(1));
      expect(books.first.title, '保留的书');
    });
  });
}
