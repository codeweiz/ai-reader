/// 阅读器设置面板
///
/// BottomSheet 形式展示字体大小、行高和背景色调节控件。
/// 通过回调将设置变更传递给父级。
library;

import 'package:flutter/material.dart';

import '../../../providers/reader_provider.dart';

/// 阅读器设置 — 字体/行高/背景色
///
/// [fontSize] 当前字号
/// [lineHeight] 当前行高
/// [bgColor] 当前背景色
/// [onFontSizeChanged] 字号变更回调
/// [onLineHeightChanged] 行高变更回调
/// [onBgColorChanged] 背景色变更回调
class ReaderSettingsSheet extends StatelessWidget {
  const ReaderSettingsSheet({
    super.key,
    required this.fontSize,
    required this.lineHeight,
    required this.bgColor,
    required this.onFontSizeChanged,
    required this.onLineHeightChanged,
    required this.onBgColorChanged,
  });

  final double fontSize;
  final double lineHeight;
  final Color bgColor;
  final ValueChanged<double> onFontSizeChanged;
  final ValueChanged<double> onLineHeightChanged;
  final ValueChanged<Color> onBgColorChanged;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Container(
      padding: const EdgeInsets.fromLTRB(24, 16, 24, 32),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 拖拽手柄
          Center(
            child: Container(
              width: 32,
              height: 4,
              decoration: BoxDecoration(
                color: colorScheme.onSurfaceVariant.withValues(alpha: 0.4),
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          const SizedBox(height: 20),
          // 标题
          Text('阅读设置', style: theme.textTheme.titleMedium),
          const SizedBox(height: 24),

          // 字体大小
          _SettingRow(
            label: '字号',
            value: '${fontSize.toInt()}',
            child: Row(
              children: [
                IconButton(
                  onPressed: fontSize > 14
                      ? () => onFontSizeChanged(fontSize - 1)
                      : null,
                  icon: const Icon(Icons.text_decrease),
                  iconSize: 20,
                ),
                Expanded(
                  child: Slider(
                    value: fontSize,
                    min: 14,
                    max: 28,
                    divisions: 14,
                    onChanged: onFontSizeChanged,
                  ),
                ),
                IconButton(
                  onPressed: fontSize < 28
                      ? () => onFontSizeChanged(fontSize + 1)
                      : null,
                  icon: const Icon(Icons.text_increase),
                  iconSize: 20,
                ),
              ],
            ),
          ),

          const SizedBox(height: 16),

          // 行高
          _SettingRow(
            label: '行高',
            value: lineHeight.toStringAsFixed(1),
            child: Slider(
              value: lineHeight,
              min: 1.4,
              max: 2.4,
              divisions: 10,
              onChanged: onLineHeightChanged,
            ),
          ),

          const SizedBox(height: 24),

          // 背景色选择
          Text(
            '背景色',
            style: theme.textTheme.labelLarge?.copyWith(
              color: colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: kReaderBackgroundColors.map((color) {
              final isSelected = bgColor.value == color.value;
              final isDark =
                  ThemeData.estimateBrightnessForColor(color) ==
                  Brightness.dark;

              return GestureDetector(
                onTap: () => onBgColorChanged(color),
                child: Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: color,
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: isSelected
                          ? colorScheme.primary
                          : colorScheme.outline.withValues(alpha: 0.3),
                      width: isSelected ? 2.5 : 1,
                    ),
                  ),
                  child: isSelected
                      ? Icon(
                          Icons.check,
                          size: 20,
                          color: isDark ? Colors.white : Colors.black87,
                        )
                      : null,
                ),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }
}

/// 设置行 — 标签 + 当前值 + 控件
class _SettingRow extends StatelessWidget {
  const _SettingRow({
    required this.label,
    required this.value,
    required this.child,
  });

  final String label;
  final String value;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text(
              label,
              style: theme.textTheme.labelLarge?.copyWith(
                color: colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(width: 8),
            Text(
              value,
              style: theme.textTheme.labelMedium?.copyWith(
                color: colorScheme.primary,
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        child,
      ],
    );
  }
}
