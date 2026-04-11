/// 阅读器底部栏
///
/// 显示当前章节进度、目录按钮和设置按钮。
/// 通过动画控制显示/隐藏。
library;

import 'package:flutter/material.dart';

/// 阅读器底栏 — 进度 + 目录 + 设置
///
/// [currentChapter] 当前章节索引
/// [totalChapters] 总章节数
/// [visible] 是否可见
/// [onOpenChapterDrawer] 点击目录按钮回调
/// [onOpenSettings] 点击设置按钮回调
/// [onChapterChanged] 进度滑块拖动回调
class ReaderBottomBar extends StatelessWidget {
  const ReaderBottomBar({
    super.key,
    required this.currentChapter,
    required this.totalChapters,
    required this.visible,
    required this.onOpenChapterDrawer,
    required this.onOpenSettings,
    this.onChapterChanged,
    this.onSummarize,
    this.onReadAloud,
  });

  final int currentChapter;
  final int totalChapters;
  final bool visible;
  final VoidCallback onOpenChapterDrawer;
  final VoidCallback onOpenSettings;
  final ValueChanged<int>? onChapterChanged;

  /// AI 总结当前章节回调
  final VoidCallback? onSummarize;

  /// 朗读当前章节回调
  final VoidCallback? onReadAloud;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return AnimatedSlide(
      offset: visible ? Offset.zero : const Offset(0, 1),
      duration: const Duration(milliseconds: 200),
      child: AnimatedOpacity(
        opacity: visible ? 1.0 : 0.0,
        duration: const Duration(milliseconds: 200),
        child: Container(
          decoration: BoxDecoration(
            color: colorScheme.surface.withValues(alpha: 0.95),
            border: Border(
              top: BorderSide(
                color: colorScheme.outlineVariant.withValues(alpha: 0.3),
              ),
            ),
          ),
          child: SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // 章节进度滑块
                  if (totalChapters > 1) ...[
                    Row(
                      children: [
                        Text(
                          '${currentChapter + 1}',
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: colorScheme.onSurfaceVariant,
                          ),
                        ),
                        Expanded(
                          child: Slider(
                            value: currentChapter.toDouble(),
                            min: 0,
                            max: (totalChapters - 1).toDouble(),
                            divisions: totalChapters > 1
                                ? totalChapters - 1
                                : null,
                            onChanged: (value) {
                              onChapterChanged?.call(value.round());
                            },
                          ),
                        ),
                        Text(
                          '$totalChapters',
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ],
                  // 操作按钮行
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: [
                      _BottomAction(
                        icon: Icons.list_rounded,
                        label: '目录',
                        onTap: onOpenChapterDrawer,
                      ),
                      _BottomAction(
                        icon: Icons.auto_awesome,
                        label: '总结',
                        onTap: onSummarize ?? () {},
                      ),
                      _BottomAction(
                        icon: Icons.headphones_rounded,
                        label: '朗读',
                        onTap: onReadAloud ?? () {},
                      ),
                      _BottomAction(
                        icon: Icons.text_fields_rounded,
                        label: '设置',
                        onTap: onOpenSettings,
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// 底栏操作按钮
class _BottomAction extends StatelessWidget {
  const _BottomAction({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 24, color: colorScheme.onSurfaceVariant),
            const SizedBox(height: 4),
            Text(
              label,
              style: theme.textTheme.labelSmall?.copyWith(
                color: colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
