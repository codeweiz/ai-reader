/// 连续阅读天数计算工具
///
/// 根据阅读日期列表计算从今天开始的连续阅读天数。
/// 纯函数实现，无副作用，便于单元测试。
library;

/// 计算从 [referenceDate] 开始往回数的连续阅读天数
///
/// [readDates] 是所有有过阅读行为的日期时间列表。
/// [referenceDate] 默认为当前时间，测试时可注入固定时间。
///
/// 逻辑说明：
/// 1. 提取所有阅读日期（去除时间部分，只保留年月日）并去重
/// 2. 从今天开始，检查昨天、前天...是否存在阅读记录
/// 3. 连续有记录则累加，遇到断档则停止
///
/// 示例：
/// - 今天、昨天、前天都读了 → 返回 3
/// - 今天没读，昨天读了 → 返回 0（必须包含今天才开始计数）
/// - 空列表 → 返回 0
int calculateStreak(List<DateTime> readDates, {DateTime? referenceDate}) {
  if (readDates.isEmpty) return 0;

  final now = referenceDate ?? DateTime.now();
  final today = DateTime(now.year, now.month, now.day);

  // 提取所有阅读日（去除时间部分，去重）
  final readDays = <DateTime>{};
  for (final date in readDates) {
    readDays.add(DateTime(date.year, date.month, date.day));
  }

  // 从今天开始往回数连续天数
  // 今天必须有阅读记录才开始计数
  if (!readDays.contains(today)) return 0;

  int streak = 0;
  DateTime checkDay = today;

  while (readDays.contains(checkDay)) {
    streak++;
    checkDay = checkDay.subtract(const Duration(days: 1));
  }

  return streak;
}
