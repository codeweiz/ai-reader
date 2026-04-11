/// 阅读统计 Provider
///
/// 聚合 BookDao、ReadingProgressDao、ReadingStatsDao 的数据，
/// 计算阅读概览指标和近 7 天阅读趋势。
/// 所有数据来自本地数据库，离线可用。
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/utils/streak_calculator.dart';
import '../models/reading_overview.dart';
import 'database_provider.dart';

/// 阅读概览数据
///
/// 聚合多个 DAO 数据，计算：
/// - 总书籍数：所有未删除书籍
/// - 完读书籍数：完成率 >= 0.95 的书籍
/// - 总阅读时长：所有进度记录的 totalReadingSeconds 之和，转为小时
/// - 连续阅读天数：基于 lastReadAt 计算
final readingOverviewProvider = FutureProvider<ReadingOverview>((ref) async {
  final bookDao = ref.watch(bookDaoProvider);
  final progressDao = ref.watch(readingProgressDaoProvider);
  final statsDao = ref.watch(readingStatsDaoProvider);

  final allBooks = await bookDao.getAllActive();
  final allProgress = await progressDao.getAllActiveProgress();
  final allStats = await statsDao.getAllActive();

  // 总阅读秒数 = 所有进度记录的 totalReadingSeconds 之和
  int totalSeconds = 0;
  for (final p in allProgress) {
    totalSeconds += p.totalReadingSeconds;
  }

  // 完成书籍数 = 完成率 >= 0.95 的统计记录数
  int completedBooks = 0;
  for (final s in allStats) {
    if (s.completionRate >= 0.95) {
      completedBooks++;
    }
  }

  // 连续阅读天数 — 基于每本书的 lastReadAt
  final readDates = allProgress.map((p) => p.lastReadAt).toList();
  final streak = calculateStreak(readDates);

  // 总阅读时长（小时，保留一位小数）
  final totalHours = double.parse((totalSeconds / 3600.0).toStringAsFixed(1));

  return ReadingOverview(
    totalBooks: allBooks.length,
    completedBooks: completedBooks,
    totalReadingHours: totalHours,
    currentStreak: streak,
  );
});

/// 近 7 天每日阅读时长（分钟）
///
/// 当前架构中 ReadingProgressEntries 只有 totalReadingSeconds
/// 而没有按天记录的阅读时长。
///
/// MVP 实现：基于 lastReadAt 进行粗略估算 —
/// 如果某天有阅读记录（lastReadAt 落在该天），则将该书的
/// 总阅读秒数按天均分（简化处理）。
///
/// TODO(扩展点): 后续需要新增 DailyReadingLog 表，
/// 在阅读器中按天记录精确的阅读时长。
final weeklyReadingProvider = FutureProvider<List<double>>((ref) async {
  final progressDao = ref.watch(readingProgressDaoProvider);
  final allProgress = await progressDao.getAllActiveProgress();

  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day);

  // 初始化 7 天数据（index 0 = 6 天前，index 6 = 今天）
  final dailyMinutes = List<double>.filled(7, 0.0);

  // 简化估算：如果某本书的 lastReadAt 在近 7 天内，
  // 将该次阅读的平均会话时长（总时长/会话数，取默认 30 分钟）计入当天
  for (final progress in allProgress) {
    final readDate = DateTime(
      progress.lastReadAt.year,
      progress.lastReadAt.month,
      progress.lastReadAt.day,
    );
    final daysAgo = today.difference(readDate).inDays;

    if (daysAgo >= 0 && daysAgo < 7) {
      final dayIndex = 6 - daysAgo;
      // 将总阅读时长的一小部分分配给最后阅读日
      // 简化处理：取总时长的 1/7（假设均匀分布）或最少 1 分钟
      final estimatedMinutes = progress.totalReadingSeconds > 0
          ? (progress.totalReadingSeconds / 60.0).clamp(1.0, double.infinity)
          : 0.0;
      dailyMinutes[dayIndex] += estimatedMinutes;
    }
  }

  return dailyMinutes;
});
