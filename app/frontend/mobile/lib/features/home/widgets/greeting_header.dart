/// 问候语 + 日期头部
///
/// 根据当前时间显示不同问候语（早上好/下午好/晚上好），
/// 附带当前日期，营造温暖的开场氛围。
library;

import 'package:flutter/material.dart';

/// 问候语头部组件
///
/// 显示时间相关的问候语和当前日期。
/// 问候语随一天中的时段变化：
/// - 5:00~11:59  早上好
/// - 12:00~17:59 下午好
/// - 18:00~4:59  晚上好
class GreetingHeader extends StatelessWidget {
  const GreetingHeader({super.key});

  /// 根据小时数生成问候语
  static String greetingForHour(int hour) {
    if (hour >= 5 && hour < 12) return '早上好';
    if (hour >= 12 && hour < 18) return '下午好';
    return '晚上好';
  }

  /// 格式化日期为中文格式
  static String formatDate(DateTime date) {
    const weekdays = ['一', '二', '三', '四', '五', '六', '日'];
    final weekday = weekdays[date.weekday - 1];
    return '${date.month}月${date.day}日 · 周$weekday';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final now = DateTime.now();
    final greeting = greetingForHour(now.hour);
    final dateStr = formatDate(now);

    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 16, 24, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            greeting,
            style: theme.textTheme.headlineMedium?.copyWith(
              fontWeight: FontWeight.w600,
              color: colorScheme.onSurface,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            dateStr,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: colorScheme.onSurface.withValues(alpha: 0.5),
            ),
          ),
        ],
      ),
    );
  }
}
