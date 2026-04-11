/// 书籍操作按钮区
///
/// 包含主操作按钮（开始/继续阅读）和次级操作行（书签数、笔记数、分享）。
/// 根据阅读进度动态切换"开始阅读"与"继续阅读 (xx%)"文案。
library;

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../database/database.dart';

/// 操作按钮区 — 主按钮 + 次级按钮行
///
/// [bookId] 书籍 ID
/// [progress] 阅读进度（null 表示未开始）
/// [bookmarkCount] 书签数量
/// [noteCount] 笔记数量
class BookActionButtons extends StatelessWidget {
  const BookActionButtons({
    super.key,
    required this.bookId,
    this.progress,
    this.bookmarkCount = 0,
    this.noteCount = 0,
  });

  final String bookId;
  final ReadingProgressEntry? progress;
  final int bookmarkCount;
  final int noteCount;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    final hasProgress = progress != null && progress!.currentPosition > 0;
    final progressPercent = hasProgress
        ? (progress!.currentPosition * 100).toInt()
        : 0;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Column(
        children: [
          // 主按钮 — 全宽
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: () => context.push('/reader/$bookId'),
              icon: Icon(
                hasProgress ? Icons.play_arrow_rounded : Icons.auto_stories,
              ),
              label: Text(hasProgress ? '继续阅读 ($progressPercent%)' : '开始阅读'),
            ),
          ),
          const SizedBox(height: 12),
          // 次级按钮行
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              _StatChip(
                icon: Icons.bookmark_outline,
                label: '$bookmarkCount',
                caption: '书签',
                colorScheme: colorScheme,
                textTheme: theme.textTheme,
              ),
              _StatChip(
                icon: Icons.note_alt_outlined,
                label: '$noteCount',
                caption: '笔记',
                colorScheme: colorScheme,
                textTheme: theme.textTheme,
              ),
              _StatChip(
                icon: Icons.share_outlined,
                label: '',
                caption: '分享',
                colorScheme: colorScheme,
                textTheme: theme.textTheme,
                onTap: () {
                  // 后续实现分享功能
                },
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// 统计小组件 — 图标 + 数量 + 标签
class _StatChip extends StatelessWidget {
  const _StatChip({
    required this.icon,
    required this.label,
    required this.caption,
    required this.colorScheme,
    required this.textTheme,
    this.onTap,
  });

  final IconData icon;
  final String label;
  final String caption;
  final ColorScheme colorScheme;
  final TextTheme textTheme;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        child: Column(
          children: [
            Icon(icon, color: colorScheme.onSurfaceVariant, size: 24),
            const SizedBox(height: 4),
            if (label.isNotEmpty)
              Text(
                label,
                style: textTheme.titleSmall?.copyWith(
                  color: colorScheme.onSurface,
                ),
              ),
            Text(
              caption,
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
