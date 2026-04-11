/// 章节目录抽屉
///
/// 侧边 Drawer 展示书籍目录和书签两个 Tab。
/// 当前章节高亮显示，点击章节条目或书签跳转。
library;

import 'package:flutter/material.dart';

import '../../../database/database.dart';
import 'bookmark_list_sheet.dart';

/// 目录抽屉 — 章节列表 + 书签列表
///
/// [chapters] 章节列表
/// [currentChapter] 当前正在阅读的章节索引
/// [onChapterSelected] 点击章节回调
/// [bookmarks] 书签列表（可选，默认空列表）
/// [onBookmarkTap] 点击书签跳转章节（可选）
/// [onBookmarkDelete] 删除书签（可选）
class ChapterDrawer extends StatelessWidget {
  const ChapterDrawer({
    super.key,
    required this.chapters,
    required this.currentChapter,
    required this.onChapterSelected,
    this.bookmarks = const [],
    this.onBookmarkTap,
    this.onBookmarkDelete,
  });

  final List<BookChapterEntry> chapters;
  final int currentChapter;
  final ValueChanged<int> onChapterSelected;

  /// 书签列表
  final List<BookmarkEntry> bookmarks;

  /// 点击书签跳转到章节
  final void Function(int chapterIndex)? onBookmarkTap;

  /// 删除书签
  final void Function(String bookmarkId)? onBookmarkDelete;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Drawer(
      child: SafeArea(
        child: DefaultTabController(
          length: 2,
          child: Column(
            children: [
              // Tab 栏
              TabBar(
                tabs: [
                  Tab(
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.list_rounded, size: 18),
                        const SizedBox(width: 6),
                        Text('目录', style: theme.textTheme.labelLarge),
                      ],
                    ),
                  ),
                  Tab(
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.bookmark_border, size: 18),
                        const SizedBox(width: 6),
                        Text('书签', style: theme.textTheme.labelLarge),
                        if (bookmarks.isNotEmpty) ...[
                          const SizedBox(width: 4),
                          _BadgeCount(count: bookmarks.length),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
              // Tab 内容
              Expanded(
                child: TabBarView(
                  children: [
                    _ChapterList(
                      chapters: chapters,
                      currentChapter: currentChapter,
                      onChapterSelected: onChapterSelected,
                    ),
                    BookmarkListSheet(
                      bookmarks: bookmarks,
                      currentChapter: currentChapter,
                      onBookmarkTap: (chapterIndex) {
                        onBookmarkTap?.call(chapterIndex);
                        Navigator.of(context).pop();
                      },
                      onBookmarkDelete: (id) {
                        onBookmarkDelete?.call(id);
                      },
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// 章节列表部分
class _ChapterList extends StatelessWidget {
  const _ChapterList({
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

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(24, 12, 24, 8),
          child: Text(
            '${chapters.length} 章',
            style: theme.textTheme.bodySmall?.copyWith(
              color: colorScheme.onSurfaceVariant,
            ),
          ),
        ),
        const Divider(height: 1),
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
                    fontWeight: isCurrent ? FontWeight.w600 : FontWeight.normal,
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
    );
  }
}

/// 书签数量角标
class _BadgeCount extends StatelessWidget {
  const _BadgeCount({required this.count});

  final int count;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
      decoration: BoxDecoration(
        color: colorScheme.primaryContainer,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Text(
        '$count',
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
          color: colorScheme.onPrimaryContainer,
          fontSize: 10,
        ),
      ),
    );
  }
}
