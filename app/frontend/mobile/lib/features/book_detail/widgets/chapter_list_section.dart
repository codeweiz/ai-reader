/// 目录列表区
///
/// 展示书籍章节目录，支持嵌套缩进（depth * 16dp）。
/// 点击章节跳转到阅读器对应位置。
library;

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../database/database.dart';

/// 目录列表区 — 章节标题 + 嵌套缩进
///
/// [bookId] 书籍 ID
/// [chapters] 章节列表
class ChapterListSection extends StatelessWidget {
  const ChapterListSection({
    super.key,
    required this.bookId,
    required this.chapters,
  });

  final String bookId;
  final List<BookChapterEntry> chapters;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 区域标题
          Padding(
            padding: const EdgeInsets.only(top: 16, bottom: 8),
            child: Row(
              children: [
                Text('目录', style: theme.textTheme.titleLarge),
                const SizedBox(width: 8),
                Text(
                  '${chapters.length} 章',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          // 章节列表
          if (chapters.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 24),
              child: Center(
                child: Text(
                  '还没有目录信息',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
              ),
            )
          else
            ...chapters.map(
              (chapter) => _ChapterTile(bookId: bookId, chapter: chapter),
            ),
        ],
      ),
    );
  }
}

/// 单个章节项
class _ChapterTile extends StatelessWidget {
  const _ChapterTile({required this.bookId, required this.chapter});

  final String bookId;
  final BookChapterEntry chapter;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    // 嵌套缩进：depth * 16dp
    final indent = chapter.depth * 16.0;

    return InkWell(
      onTap: () {
        // 跳转到阅读器的对应章节
        context.push('/reader/$bookId?chapter=${chapter.chapterIndex}');
      },
      child: Padding(
        padding: EdgeInsets.only(left: indent, top: 10, bottom: 10, right: 8),
        child: Row(
          children: [
            Expanded(
              child: Text(
                chapter.title,
                style: chapter.depth == 0
                    ? theme.textTheme.bodyMedium
                    : theme.textTheme.bodySmall?.copyWith(
                        color: colorScheme.onSurfaceVariant,
                      ),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            if (chapter.wordCount > 0) ...[
              const SizedBox(width: 8),
              Text(
                _formatWordCount(chapter.wordCount),
                style: theme.textTheme.labelSmall?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  /// 格式化字数显示
  String _formatWordCount(int count) {
    if (count >= 10000) {
      return '${(count / 10000).toStringAsFixed(1)}万字';
    }
    return '$count字';
  }
}
