/// 主页 Provider 集成测试
///
/// 验证主页核心逻辑：问候语生成、每日哲句选取、
/// 继续阅读列表的数据关联。使用内存数据库和 ProviderContainer。
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:ai_reader/database/database.dart';
import 'package:ai_reader/database/daos/book_dao.dart';
import 'package:ai_reader/database/daos/reading_progress_dao.dart';
import 'package:ai_reader/features/home/widgets/greeting_header.dart';
import 'package:ai_reader/features/home/widgets/daily_quote.dart';
import 'package:ai_reader/providers/book_provider.dart';
import 'package:ai_reader/providers/database_provider.dart';
import 'package:ai_reader/providers/reading_provider.dart';

import '../../database/engine/test_helpers.dart';

void main() {
  group('GreetingHeader 问候语逻辑', () {
    test('凌晨 3 点应显示"晚上好"', () {
      expect(GreetingHeader.greetingForHour(3), '晚上好');
    });

    test('早上 8 点应显示"早上好"', () {
      expect(GreetingHeader.greetingForHour(8), '早上好');
    });

    test('下午 14 点应显示"下午好"', () {
      expect(GreetingHeader.greetingForHour(14), '下午好');
    });

    test('晚上 20 点应显示"晚上好"', () {
      expect(GreetingHeader.greetingForHour(20), '晚上好');
    });

    test('边界：5 点应显示"早上好"', () {
      expect(GreetingHeader.greetingForHour(5), '早上好');
    });

    test('边界：12 点应显示"下午好"', () {
      expect(GreetingHeader.greetingForHour(12), '下午好');
    });

    test('边界：18 点应显示"晚上好"', () {
      expect(GreetingHeader.greetingForHour(18), '晚上好');
    });

    test('日期格式化应包含月日和星期', () {
      // 2026-04-11 是周六
      final date = DateTime(2026, 4, 11);
      final formatted = GreetingHeader.formatDate(date);
      expect(formatted, contains('4月11日'));
      expect(formatted, contains('周六'));
    });
  });

  group('DailyQuote 每日哲句逻辑', () {
    test('同一天返回相同的名言', () {
      final date = DateTime(2026, 4, 11);
      final q1 = DailyQuote.quoteForDate(date);
      final q2 = DailyQuote.quoteForDate(date);
      expect(q1.text, q2.text);
      expect(q1.source, q2.source);
    });

    test('不同天可能返回不同的名言', () {
      final day1 = DateTime(2026, 4, 11);
      final day2 = DateTime(2026, 4, 12);
      // 不同日期应至少有不同的可能性（不强求一定不同）
      final q1 = DailyQuote.quoteForDate(day1);
      final q2 = DailyQuote.quoteForDate(day2);
      // 确保返回的是有效的名言对象
      expect(q1.text, isNotEmpty);
      expect(q1.source, isNotEmpty);
      expect(q2.text, isNotEmpty);
      expect(q2.source, isNotEmpty);
    });

    test('返回的名言文本和出处都不为空', () {
      for (int day = 1; day <= 31; day++) {
        final quote = DailyQuote.quoteForDate(DateTime(2026, 1, day));
        expect(quote.text, isNotEmpty, reason: '日期 1月${day}日 的名言文本不应为空');
        expect(quote.source, isNotEmpty, reason: '日期 1月${day}日 的名言出处不应为空');
      }
    });
  });

  group('主页继续阅读数据逻辑', () {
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

    test('无阅读记录时 continueReadingProvider 返回空列表', () async {
      final progress = await container.read(continueReadingProvider.future);
      expect(progress, isEmpty);
    });

    test('有阅读记录时返回按最后阅读时间倒序的列表', () async {
      final bookDao = BookDao(db);
      final progressDao = ReadingProgressDao(db);

      // 插入两本书
      await bookDao.upsert(testBook(id: 'b1', title: '书籍一'));
      await bookDao.upsert(testBook(id: 'b2', title: '书籍二'));

      // 插入阅读进度（b2 更晚阅读）
      final earlier = DateTime(2026, 4, 10);
      final later = DateTime(2026, 4, 11);

      await progressDao.upsertProgress(
        testReadingProgress(
          id: 'p1',
          bookId: 'b1',
          currentPosition: 0.3,
          lastReadAt: earlier,
        ),
      );
      await progressDao.upsertProgress(
        testReadingProgress(
          id: 'p2',
          bookId: 'b2',
          currentPosition: 0.7,
          lastReadAt: later,
        ),
      );

      final progress = await container.read(continueReadingProvider.future);

      expect(progress, hasLength(2));
      // 最后阅读的在前面
      expect(progress.first.bookId, 'b2');
      expect(progress.last.bookId, 'b1');
    });

    test('可以通过 bookDetailProvider 关联到书籍元数据', () async {
      final bookDao = BookDao(db);
      await bookDao.upsert(testBook(id: 'b1', title: '人间失格', author: '太宰治'));

      final book = await container.read(bookDetailProvider('b1').future);

      expect(book, isNotNull);
      expect(book!.title, '人间失格');
      expect(book.author, '太宰治');
    });

    test('不存在的书籍 ID 返回 null', () async {
      final book = await container.read(
        bookDetailProvider('nonexistent').future,
      );
      expect(book, isNull);
    });
  });
}
