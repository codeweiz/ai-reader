/// 阅读数据行
///
/// 3 个指标并排展示：总阅读时长、完读本数、连续天数。
/// MVP 阶段使用占位值，后续接入真实统计数据。
library;

import 'package:flutter/material.dart';

/// 阅读数据行 — 3 个并排指标
class StatsRow extends StatelessWidget {
  const StatsRow({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 16),
        child: Row(
          children: [
            Expanded(
              child: _StatColumn(value: '0', label: '总阅读(小时)'),
            ),
            Container(
              width: 1,
              height: 36,
              color: colorScheme.outlineVariant.withValues(alpha: 0.3),
            ),
            Expanded(
              child: _StatColumn(value: '0', label: '完读(本)'),
            ),
            Container(
              width: 1,
              height: 36,
              color: colorScheme.outlineVariant.withValues(alpha: 0.3),
            ),
            Expanded(
              child: _StatColumn(value: '0', label: '连续(天)'),
            ),
          ],
        ),
      ),
    );
  }
}

/// 单列统计指标
class _StatColumn extends StatelessWidget {
  const _StatColumn({required this.value, required this.label});

  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          value,
          style: theme.textTheme.headlineSmall?.copyWith(
            fontWeight: FontWeight.w600,
            color: colorScheme.onSurface,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          label,
          style: theme.textTheme.labelSmall?.copyWith(
            color: colorScheme.onSurface.withValues(alpha: 0.5),
          ),
        ),
      ],
    );
  }
}
