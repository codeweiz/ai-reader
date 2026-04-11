/// 阅读统计 Provider 测试
///
/// 验证 readingOverviewProvider 和 weeklyReadingProvider
/// 正确聚合数据库数据、计算统计指标。
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:ai_reader/database/database.dart';
import 'package:ai_reader/database/daos/book_dao.dart';
import 'package:ai_reader/database/daos/reading_progress_dao.dart';
import 'package:ai_reader/database/daos/reading_stats_dao.dart';
import 'package:ai_reader/models/reading_overview.dart';
import 'package:ai_reader/providers/database_provider.dart';
import 'package:ai_reader/providers/stats_provider.dart';

import '../database/engine/test_helpers.dart';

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

  group('readingOverviewProvider', () {
    test('无数据时返回零值概览', () async {
      final overview = await container.read(readingOverviewProvider.future);

      expect(overview.totalBooks, 0);
      expect(overview.completedBooks, 0);
      expect(overview.totalReadingHours, 0.0);
      expect(overview.currentStreak, 0);
    });

    test('正确统计总书籍数', () async {
      final bookDao = BookDao(db);
      await bookDao.upsert(testBook(id: 'b1', title: '书籍一'));
      await bookDao.upsert(testBook(id: 'b2', title: '书籍二'));
      await bookDao.upsert(testBook(id: 'b3', title: '书籍三'));

      final overview = await container.read(readingOverviewProvider.future);

      expect(overview.totalBooks, 3);
    });

    test('软删除的书籍不计入总数', () async {
      final bookDao = BookDao(db);
      await bookDao.upsert(testBook(id: 'b1', title: '书籍一'));
      await bookDao.upsert(
        testBook(id: 'b2', title: '已删除', deletedAt: DateTime.now()),
      );

      final overview = await container.read(readingOverviewProvider.future);

      expect(overview.totalBooks, 1);
    });

    test('正确统计完读书籍数（completionRate >= 0.95）', () async {
      final bookDao = BookDao(db);
      await bookDao.upsert(testBook(id: 'b1'));
      await bookDao.upsert(testBook(id: 'b2'));
      await bookDao.upsert(testBook(id: 'b3'));

      final statsDao = ReadingStatsDao(db);
      await statsDao.upsertStats(
        testReadingStats(id: 's1', bookId: 'b1', completionRate: 1.0),
      );
      await statsDao.upsertStats(
        testReadingStats(id: 's2', bookId: 'b2', completionRate: 0.95),
      );
      await statsDao.upsertStats(
        testReadingStats(id: 's3', bookId: 'b3', completionRate: 0.5),
      );

      final overview = await container.read(readingOverviewProvider.future);

      expect(overview.completedBooks, 2);
    });

    test('正确计算总阅读时长（秒转小时）', () async {
      final progressDao = ReadingProgressDao(db);
      // 3600 秒 = 1 小时
      await progressDao.upsertProgress(
        testReadingProgress(id: 'p1', bookId: 'b1', totalReadingSeconds: 3600),
      );
      // 5400 秒 = 1.5 小时
      await progressDao.upsertProgress(
        testReadingProgress(id: 'p2', bookId: 'b2', totalReadingSeconds: 5400),
      );

      final overview = await container.read(readingOverviewProvider.future);

      // 总计 9000 秒 = 2.5 小时
      expect(overview.totalReadingHours, 2.5);
    });

    test('总阅读时长为 0 秒时返回 0.0 小时', () async {
      final progressDao = ReadingProgressDao(db);
      await progressDao.upsertProgress(
        testReadingProgress(id: 'p1', bookId: 'b1', totalReadingSeconds: 0),
      );

      final overview = await container.read(readingOverviewProvider.future);

      expect(overview.totalReadingHours, 0.0);
    });
  });

  group('weeklyReadingProvider', () {
    test('无数据时返回 7 个 0', () async {
      final minutes = await container.read(weeklyReadingProvider.future);

      expect(minutes, hasLength(7));
      expect(minutes.every((m) => m == 0.0), isTrue);
    });

    test('返回值长度始终为 7', () async {
      final progressDao = ReadingProgressDao(db);
      await progressDao.upsertProgress(
        testReadingProgress(
          id: 'p1',
          bookId: 'b1',
          totalReadingSeconds: 1800,
          lastReadAt: DateTime.now(),
        ),
      );

      final minutes = await container.read(weeklyReadingProvider.future);

      expect(minutes, hasLength(7));
    });

    test('今天有阅读记录时最后一个元素大于 0', () async {
      final progressDao = ReadingProgressDao(db);
      await progressDao.upsertProgress(
        testReadingProgress(
          id: 'p1',
          bookId: 'b1',
          totalReadingSeconds: 1800, // 30 分钟
          lastReadAt: DateTime.now(),
        ),
      );

      final minutes = await container.read(weeklyReadingProvider.future);

      // index 6 = 今天
      expect(minutes[6], greaterThan(0.0));
    });

    test('超过 7 天前的记录不计入', () async {
      final progressDao = ReadingProgressDao(db);
      await progressDao.upsertProgress(
        testReadingProgress(
          id: 'p1',
          bookId: 'b1',
          totalReadingSeconds: 3600,
          lastReadAt: DateTime.now().subtract(const Duration(days: 10)),
          createdAt: DateTime.now().subtract(const Duration(days: 10)),
          updatedAt: DateTime.now().subtract(const Duration(days: 10)),
        ),
      );

      final minutes = await container.read(weeklyReadingProvider.future);

      expect(minutes.every((m) => m == 0.0), isTrue);
    });
  });

  group('ReadingOverview 模型', () {
    test('empty 常量所有字段为零值', () {
      const overview = ReadingOverview.empty;

      expect(overview.totalBooks, 0);
      expect(overview.completedBooks, 0);
      expect(overview.totalReadingHours, 0.0);
      expect(overview.currentStreak, 0);
    });

    test('相等性比较', () {
      const a = ReadingOverview(
        totalBooks: 5,
        completedBooks: 2,
        totalReadingHours: 10.5,
        currentStreak: 3,
      );
      const b = ReadingOverview(
        totalBooks: 5,
        completedBooks: 2,
        totalReadingHours: 10.5,
        currentStreak: 3,
      );

      expect(a, equals(b));
      expect(a.hashCode, equals(b.hashCode));
    });

    test('不同值不相等', () {
      const a = ReadingOverview(
        totalBooks: 5,
        completedBooks: 2,
        totalReadingHours: 10.5,
        currentStreak: 3,
      );
      const b = ReadingOverview(
        totalBooks: 5,
        completedBooks: 3,
        totalReadingHours: 10.5,
        currentStreak: 3,
      );

      expect(a, isNot(equals(b)));
    });

    test('toString 包含所有字段', () {
      const overview = ReadingOverview(
        totalBooks: 5,
        completedBooks: 2,
        totalReadingHours: 10.5,
        currentStreak: 3,
      );

      final str = overview.toString();
      expect(str, contains('totalBooks: 5'));
      expect(str, contains('completedBooks: 2'));
      expect(str, contains('totalReadingHours: 10.5'));
      expect(str, contains('currentStreak: 3'));
    });
  });
}
