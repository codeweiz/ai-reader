/// 章节目录抽屉
///
/// 侧边 Drawer 展示书籍目录列表。
/// 当前章节高亮显示，点击章节条目跳转。
library;

import 'package:flutter/material.dart';

import '../../../database/database.dart';

/// 目录抽屉 — 章节列表
///
/// [chapters] 章节列表
/// [currentChapter] 当前正在阅读的章节索引
/// [onChapterSelected] 点击章节回调
class ChapterDrawer extends StatelessWidget {
  const ChapterDrawer({
    super.key,
    required this.chapters,
    required this.currentChapter,
    required this.onChapterSelected,
  });

  final List<BookChapterEntry> chapters;
  final int currentChapter;
  final ValueChanged<int> onChapterSelected;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Drawer(
      child: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // 标题
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 16, 24, 8),
              child: Text('目录', style: theme.textTheme.titleLarge),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 0, 24, 12),
              child: Text(
                '${chapters.length} 章',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                ),
              ),
            ),
            const Divider(height: 1),
            // 章节列表
            Expanded(
              child: ListView.builder(
                itemCount: chapters.length,
                itemBuilder: (context, index) {
                  final chapter = chapters[index];
                  final isCurrent = index == currentChapter;

                  return ListTile(
                    selected: isCurrent,
                    selectedTileColor: colorScheme.primaryContainer.withValues(
                      alpha: 0.3,
                    ),
                    leading: isCurrent
                        ? Icon(
                            Icons.play_arrow_rounded,
                            size: 20,
                            color: colorScheme.primary,
                          )
                        : SizedBox(
                            width: 20,
                            child: Text(
                              '${index + 1}',
                              style: theme.textTheme.labelSmall?.copyWith(
                                color: colorScheme.onSurfaceVariant,
                              ),
                              textAlign: TextAlign.center,
                            ),
                          ),
                    title: Text(
                      chapter.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        fontWeight: isCurrent
                            ? FontWeight.w600
                            : FontWeight.normal,
                        color: isCurrent
                            ? colorScheme.primary
                            : colorScheme.onSurface,
                      ),
                    ),
                    onTap: () {
                      onChapterSelected(index);
                      Navigator.of(context).pop(); // 关闭 Drawer
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
