/// 阅读概览卡片
///
/// 展示总阅读时长、已读书籍数、连续阅读天数等核心指标。
/// 四个指标分两行两列展示，数字大号突出，标签小号辅助。
/// 配色跟随 M3 主题，无硬编码颜色。
library;

import 'package:flutter/material.dart';

import '../../../models/reading_overview.dart';

/// 阅读概览卡片 — 核心阅读指标展示
///
/// 展示 4 个核心指标：
/// - 总书籍 / 已读完
/// - 总阅读时长（小时）
/// - 连续阅读天数
class ReadingOverviewCard extends StatelessWidget {
  const ReadingOverviewCard({super.key, required this.overview});

  /// 阅读概览数据
  final ReadingOverview overview;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // 标题行
            Row(
              children: [
                Icon(
                  Icons.auto_graph_outlined,
                  size: 20,
                  color: colorScheme.primary,
                ),
                const SizedBox(width: 8),
                Text(
                  '阅读概览',
                  style: theme.textTheme.titleSmall?.copyWith(
                    color: colorScheme.primary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            // 指标网格 2x2
            Row(
              children: [
                Expanded(
                  child: _MetricTile(
                    value: '${overview.totalBooks}',
                    label: '总书籍',
                    icon: Icons.menu_book_outlined,
                  ),
                ),
                Expanded(
                  child: _MetricTile(
                    value: '${overview.completedBooks}',
                    label: '已读完',
                    icon: Icons.check_circle_outline,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: _MetricTile(
                    value: _formatHours(overview.totalReadingHours),
                    label: '阅读时长',
                    unit: '小时',
                    icon: Icons.schedule_outlined,
                  ),
                ),
                Expanded(
                  child: _MetricTile(
                    value: '${overview.currentStreak}',
                    label: '连续阅读',
                    unit: '天',
                    icon: Icons.local_fire_department_outlined,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  /// 格式化小时数：去掉末尾的 .0
  String _formatHours(double hours) {
    if (hours == hours.truncateToDouble()) {
      return hours.toInt().toString();
    }
    return hours.toStringAsFixed(1);
  }
}

/// 单个指标 Tile — 图标 + 数值 + 标签
class _MetricTile extends StatelessWidget {
  const _MetricTile({
    required this.value,
    required this.label,
    required this.icon,
    this.unit,
  });

  final String value;
  final String label;
  final IconData icon;
  final String? unit;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Row(
      children: [
        Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: colorScheme.primaryContainer.withValues(alpha: 0.4),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(icon, size: 20, color: colorScheme.primary),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.baseline,
                textBaseline: TextBaseline.alphabetic,
                children: [
                  Text(
                    value,
                    style: theme.textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: colorScheme.onSurface,
                    ),
                  ),
                  if (unit != null) ...[
                    const SizedBox(width: 2),
                    Text(
                      unit!,
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: colorScheme.onSurface.withValues(alpha: 0.5),
                      ),
                    ),
                  ],
                ],
              ),
              Text(
                label,
                style: theme.textTheme.labelSmall?.copyWith(
                  color: colorScheme.onSurface.withValues(alpha: 0.5),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
