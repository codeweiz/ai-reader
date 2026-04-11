/// 阅读时长趋势图
///
/// 柱状图展示近 7 天每日阅读时长（分钟）。
/// 使用 fl_chart 绘制，配色跟随 M3 主题。
/// 无数据时展示情感化空状态提示。
library;

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';

/// 阅读时长趋势图 — 近 7 天柱状图
///
/// [dailyMinutes] 长度为 7，index 0 = 6 天前，index 6 = 今天。
/// 柱子使用 M3 primary 色，今天的柱子使用更高饱和度。
/// 所有值为 0 时显示情感化空状态。
class ReadingStatsChart extends StatelessWidget {
  const ReadingStatsChart({super.key, required this.dailyMinutes});

  /// 近 7 天每日阅读分钟数
  final List<double> dailyMinutes;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    final hasData = dailyMinutes.any((m) => m > 0);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // 标题行
            Row(
              children: [
                Icon(
                  Icons.bar_chart_outlined,
                  size: 20,
                  color: colorScheme.primary,
                ),
                const SizedBox(width: 8),
                Text(
                  '本周阅读',
                  style: theme.textTheme.titleSmall?.copyWith(
                    color: colorScheme.primary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            // 图表或空状态
            SizedBox(
              height: 160,
              child: hasData ? _buildChart(context) : _buildEmptyState(context),
            ),
          ],
        ),
      ),
    );
  }

  /// 构建柱状图
  Widget _buildChart(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    // 计算 Y 轴最大值（向上取整到 10 的倍数）
    double maxMinutes = 0;
    for (final m in dailyMinutes) {
      if (m > maxMinutes) maxMinutes = m;
    }
    final maxY = maxMinutes <= 0 ? 60.0 : (((maxMinutes / 10).ceil()) * 10.0);

    return BarChart(
      BarChartData(
        alignment: BarChartAlignment.spaceAround,
        maxY: maxY,
        minY: 0,
        barTouchData: BarTouchData(
          enabled: true,
          touchTooltipData: BarTouchTooltipData(
            tooltipRoundedRadius: 8,
            getTooltipItem: (group, groupIndex, rod, rodIndex) {
              final minutes = rod.toY.round();
              return BarTooltipItem(
                '$minutes 分钟',
                theme.textTheme.labelSmall!.copyWith(
                  color: colorScheme.onPrimary,
                ),
              );
            },
          ),
        ),
        titlesData: FlTitlesData(
          show: true,
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              getTitlesWidget: (value, meta) {
                return Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Text(
                    _weekdayLabel(value.toInt()),
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: colorScheme.onSurface.withValues(alpha: 0.5),
                    ),
                  ),
                );
              },
              reservedSize: 28,
            ),
          ),
          leftTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 36,
              getTitlesWidget: (value, meta) {
                // 只显示 0 和最大值
                if (value == 0 || value == maxY) {
                  return Text(
                    '${value.toInt()}',
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: colorScheme.onSurface.withValues(alpha: 0.4),
                    ),
                  );
                }
                return const SizedBox.shrink();
              },
            ),
          ),
          topTitles: const AxisTitles(
            sideTitles: SideTitles(showTitles: false),
          ),
          rightTitles: const AxisTitles(
            sideTitles: SideTitles(showTitles: false),
          ),
        ),
        gridData: FlGridData(
          show: true,
          drawVerticalLine: false,
          horizontalInterval: maxY / 2,
          getDrawingHorizontalLine: (value) {
            return FlLine(
              color: colorScheme.outlineVariant.withValues(alpha: 0.3),
              strokeWidth: 0.5,
            );
          },
        ),
        borderData: FlBorderData(show: false),
        barGroups: List.generate(7, (index) {
          final isToday = index == 6;
          return BarChartGroupData(
            x: index,
            barRods: [
              BarChartRodData(
                toY: dailyMinutes[index],
                width: 20,
                borderRadius: const BorderRadius.only(
                  topLeft: Radius.circular(4),
                  topRight: Radius.circular(4),
                ),
                color: isToday
                    ? colorScheme.primary
                    : colorScheme.primary.withValues(alpha: 0.5),
              ),
            ],
          );
        }),
      ),
    );
  }

  /// 空状态 — 情感化提示
  Widget _buildEmptyState(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.auto_stories_outlined,
            size: 36,
            color: colorScheme.onSurface.withValues(alpha: 0.2),
          ),
          const SizedBox(height: 12),
          Text(
            '每一分钟的阅读，都是在投资未来的自己',
            textAlign: TextAlign.center,
            style: theme.textTheme.bodySmall?.copyWith(
              color: colorScheme.onSurface.withValues(alpha: 0.4),
            ),
          ),
        ],
      ),
    );
  }

  /// 获取对应 index 的周几标签
  ///
  /// index 0 = 6 天前，index 6 = 今天
  String _weekdayLabel(int index) {
    final now = DateTime.now();
    final day = now.subtract(Duration(days: 6 - index));
    const labels = ['一', '二', '三', '四', '五', '六', '日'];
    // DateTime.weekday: 1=Monday, 7=Sunday
    return labels[day.weekday - 1];
  }
}
