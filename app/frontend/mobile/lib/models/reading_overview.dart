/// 阅读概览数据模型
///
/// 聚合多个数据源计算出的阅读概览指标，
/// 供 Profile 页面展示阅读统计信息。
library;

/// 阅读概览 — 不可变值对象
///
/// 包含核心阅读指标：
/// - [totalBooks]: 总书籍数
/// - [completedBooks]: 已读完的书籍数
/// - [totalReadingHours]: 总阅读时长（小时，保留一位小数）
/// - [currentStreak]: 连续阅读天数
class ReadingOverview {
  const ReadingOverview({
    required this.totalBooks,
    required this.completedBooks,
    required this.totalReadingHours,
    required this.currentStreak,
  });

  /// 空概览（无任何数据时使用）
  static const empty = ReadingOverview(
    totalBooks: 0,
    completedBooks: 0,
    totalReadingHours: 0.0,
    currentStreak: 0,
  );

  /// 总书籍数
  final int totalBooks;

  /// 已读完的书籍数（进度 >= 95%）
  final int completedBooks;

  /// 总阅读时长（小时）
  final double totalReadingHours;

  /// 连续阅读天数
  final int currentStreak;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ReadingOverview &&
          runtimeType == other.runtimeType &&
          totalBooks == other.totalBooks &&
          completedBooks == other.completedBooks &&
          totalReadingHours == other.totalReadingHours &&
          currentStreak == other.currentStreak;

  @override
  int get hashCode =>
      totalBooks.hashCode ^
      completedBooks.hashCode ^
      totalReadingHours.hashCode ^
      currentStreak.hashCode;

  @override
  String toString() =>
      'ReadingOverview(totalBooks: $totalBooks, completedBooks: $completedBooks, '
      'totalReadingHours: $totalReadingHours, currentStreak: $currentStreak)';
}
