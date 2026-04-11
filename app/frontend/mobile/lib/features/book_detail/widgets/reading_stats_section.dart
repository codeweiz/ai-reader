/// 阅读统计区
///
/// 展示阅读时长、进度百分比、开始日期和进度条。
/// 仅在有阅读进度时显示。
library;

import 'package:flutter/material.dart';

import '../../../database/database.dart';

/// 阅读统计区 — 时长、进度、日期 + 进度条
///
/// [progress] 阅读进度（null 时返回空 Widget）
class ReadingStatsSection extends StatelessWidget {
  const ReadingStatsSection({super.key, this.progress});

  final ReadingProgressEntry? progress;

  @override
  Widget build(BuildContext context) {
    if (progress == null) return const SizedBox.shrink();

    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final percent = (progress!.currentPosition * 100).toInt();
    final readingMinutes = progress!.totalReadingSeconds ~/ 60;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('阅读统计', style: theme.textTheme.titleLarge),
          const SizedBox(height: 12),
          Row(
            children: [
              _StatCard(
                icon: Icons.timer_outlined,
                value: _formatReadingTime(readingMinutes),
                label: '阅读时长',
                colorScheme: colorScheme,
                textTheme: theme.textTheme,
              ),
              const SizedBox(width: 12),
              _StatCard(
                icon: Icons.trending_up,
                value: '$percent%',
                label: '阅读进度',
                colorScheme: colorScheme,
                textTheme: theme.textTheme,
              ),
              const SizedBox(width: 12),
              _StatCard(
                icon: Icons.calendar_today_outlined,
                value: _formatDate(progress!.createdAt),
                label: '开始日期',
                colorScheme: colorScheme,
                textTheme: theme.textTheme,
              ),
            ],
          ),
          const SizedBox(height: 8),
          // 进度条
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: progress!.currentPosition,
              minHeight: 6,
              backgroundColor: colorScheme.surfaceContainerHighest,
              valueColor: AlwaysStoppedAnimation(colorScheme.primary),
            ),
          ),
          const SizedBox(height: 16),
        ],
      ),
    );
  }

  /// 格式化阅读时长
  String _formatReadingTime(int minutes) {
    if (minutes < 60) return '${minutes}分钟';
    final hours = minutes ~/ 60;
    final mins = minutes % 60;
    if (mins == 0) return '${hours}小时';
    return '$hours小时${mins}分';
  }

  /// 格式化日期
  String _formatDate(DateTime date) {
    return '${date.month}/${date.day}';
  }
}

/// 统计卡片 — 单个数据项
class _StatCard extends StatelessWidget {
  const _StatCard({
    required this.icon,
    required this.value,
    required this.label,
    required this.colorScheme,
    required this.textTheme,
  });

  final IconData icon;
  final String value;
  final String label;
  final ColorScheme colorScheme;
  final TextTheme textTheme;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: colorScheme.surfaceContainerLow,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          children: [
            Icon(icon, size: 20, color: colorScheme.primary),
            const SizedBox(height: 4),
            Text(
              value,
              style: textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
            Text(
              label,
              style: textTheme.labelSmall?.copyWith(
                color: colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
