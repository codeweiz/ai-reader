/// 书签列表面板
///
/// 展示当前书籍的所有书签，点击可跳转到对应章节。
/// 支持滑动删除，空状态显示温暖提示。
library;

import 'package:flutter/material.dart';

import '../../../database/database.dart';

/// 书签列表面板 — 展示书签 + 跳转 + 删除
///
/// [bookmarks] 当前书籍的书签列表
/// [currentChapter] 当前正在阅读的章节索引（高亮标识）
/// [onBookmarkTap] 点击书签跳转到章节
/// [onBookmarkDelete] 删除书签
class BookmarkListSheet extends StatelessWidget {
  const BookmarkListSheet({
    super.key,
    required this.bookmarks,
    required this.currentChapter,
    required this.onBookmarkTap,
    required this.onBookmarkDelete,
  });

  final List<BookmarkEntry> bookmarks;
  final int currentChapter;
  final void Function(int chapterIndex) onBookmarkTap;
  final void Function(String bookmarkId) onBookmarkDelete;

  @override
  Widget build(BuildContext context) {
    if (bookmarks.isEmpty) {
      return _buildEmptyState(context);
    }

    return _buildBookmarkList(context);
  }

  /// 空状态 — 没有书签时的温暖提示
  Widget _buildEmptyState(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.bookmark_border,
              size: 48,
              color: colorScheme.onSurfaceVariant.withValues(alpha: 0.4),
            ),
            const SizedBox(height: 16),
            Text(
              '还没有书签',
              style: theme.textTheme.titleSmall?.copyWith(
                color: colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              '读到喜欢的段落，随手标记一下吧',
              style: theme.textTheme.bodySmall?.copyWith(
                color: colorScheme.onSurfaceVariant.withValues(alpha: 0.7),
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  /// 书签列表
  Widget _buildBookmarkList(BuildContext context) {
    return ListView.builder(
      padding: const EdgeInsets.symmetric(vertical: 8),
      itemCount: bookmarks.length,
      itemBuilder: (context, index) {
        final bookmark = bookmarks[index];
        return _BookmarkTile(
          bookmark: bookmark,
          isCurrent: bookmark.chapterIndex == currentChapter,
          onTap: () {
            final chapter = bookmark.chapterIndex ?? 0;
            onBookmarkTap(chapter);
          },
          onDelete: () => onBookmarkDelete(bookmark.id),
        );
      },
    );
  }
}

/// 单个书签条目
class _BookmarkTile extends StatelessWidget {
  const _BookmarkTile({
    required this.bookmark,
    required this.isCurrent,
    required this.onTap,
    required this.onDelete,
  });

  final BookmarkEntry bookmark;
  final bool isCurrent;
  final VoidCallback onTap;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    final chapterLabel = bookmark.chapterIndex != null
        ? '第 ${bookmark.chapterIndex! + 1} 章'
        : '未知位置';
    final titleText = bookmark.title ?? chapterLabel;

    return Dismissible(
      key: ValueKey(bookmark.id),
      direction: DismissDirection.endToStart,
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 24),
        color: colorScheme.errorContainer,
        child: Icon(Icons.delete_outline, color: colorScheme.onErrorContainer),
      ),
      onDismissed: (_) => onDelete(),
      child: ListTile(
        selected: isCurrent,
        selectedTileColor: colorScheme.primaryContainer.withValues(alpha: 0.3),
        leading: Icon(
          Icons.bookmark,
          color: isCurrent ? colorScheme.primary : colorScheme.onSurfaceVariant,
          size: 20,
        ),
        title: Text(
          titleText,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: theme.textTheme.bodyMedium?.copyWith(
            fontWeight: isCurrent ? FontWeight.w600 : FontWeight.normal,
            color: isCurrent ? colorScheme.primary : colorScheme.onSurface,
          ),
        ),
        subtitle: Text(
          _formatTimestamp(bookmark.createdAt),
          style: theme.textTheme.bodySmall?.copyWith(
            color: colorScheme.onSurfaceVariant.withValues(alpha: 0.7),
          ),
        ),
        onTap: onTap,
      ),
    );
  }

  /// 格式化时间戳为友好显示
  String _formatTimestamp(DateTime dateTime) {
    final now = DateTime.now();
    final diff = now.difference(dateTime);

    if (diff.inMinutes < 1) return '刚刚';
    if (diff.inHours < 1) return '${diff.inMinutes} 分钟前';
    if (diff.inDays < 1) return '${diff.inHours} 小时前';
    if (diff.inDays < 30) return '${diff.inDays} 天前';

    return '${dateTime.month}/${dateTime.day}';
  }
}
