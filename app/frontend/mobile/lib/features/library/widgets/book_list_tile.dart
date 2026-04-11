/// 列表视图书籍卡片
///
/// 左侧封面缩略图（60x90），中间书名+作者+分类标签，
/// 右侧格式徽章+进度百分比。点击跳转详情，长按弹出操作菜单。
library;

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';

import '../../../database/database.dart';
import 'book_action_sheet.dart';

/// 列表视图书籍条目 — 紧凑横排布局
///
/// [book] 书籍数据
/// [progress] 阅读进度（0.0~1.0），null 表示未开始阅读
/// [onDelete] 删除回调
class BookListTile extends StatelessWidget {
  const BookListTile({
    super.key,
    required this.book,
    this.progress,
    this.onDelete,
  });

  final BookEntry book;
  final double? progress;
  final VoidCallback? onDelete;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return InkWell(
      onTap: () => context.go('/books/${book.id}'),
      onLongPress: () {
        HapticFeedback.mediumImpact();
        showBookActionSheet(context: context, book: book, onDelete: onDelete);
      },
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        child: Row(
          children: [
            // 左侧封面缩略图
            _ListCover(book: book),
            const SizedBox(width: 12),
            // 中间：书名 + 作者 + 分类
            Expanded(child: _ListBookInfo(book: book)),
            const SizedBox(width: 8),
            // 右侧：格式 + 进度
            _TrailingInfo(
              format: book.format,
              progress: progress,
              colorScheme: colorScheme,
            ),
          ],
        ),
      ),
    );
  }
}

/// 列表视图封面缩略图（60x90）
class _ListCover extends StatelessWidget {
  const _ListCover({required this.book});

  final BookEntry book;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    const double width = 60;
    const double height = 90;

    return ClipRRect(
      borderRadius: BorderRadius.circular(6),
      child: SizedBox(
        width: width,
        height: height,
        child: _buildCover(context, colorScheme),
      ),
    );
  }

  Widget _buildCover(BuildContext context, ColorScheme colorScheme) {
    if (book.coverUrl != null && book.coverUrl!.isNotEmpty) {
      return CachedNetworkImage(
        imageUrl: book.coverUrl!,
        fit: BoxFit.cover,
        placeholder: (_, __) => _miniPlaceholder(context, colorScheme),
        errorWidget: (_, __, ___) => _miniPlaceholder(context, colorScheme),
      );
    }
    return _miniPlaceholder(context, colorScheme);
  }

  Widget _miniPlaceholder(BuildContext context, ColorScheme colorScheme) {
    final firstChar = book.title.isNotEmpty ? book.title.characters.first : '?';
    final hueShift = (book.title.hashCode % 360).abs().toDouble();

    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            HSLColor.fromAHSL(1, hueShift, 0.3, 0.7).toColor(),
            HSLColor.fromAHSL(1, (hueShift + 40) % 360, 0.4, 0.5).toColor(),
          ],
        ),
      ),
      alignment: Alignment.center,
      child: Text(
        firstChar,
        style: Theme.of(context).textTheme.titleLarge?.copyWith(
          color: Colors.white,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }
}

/// 列表视图书名 + 作者 + 分类标签
class _ListBookInfo extends StatelessWidget {
  const _ListBookInfo({required this.book});

  final BookEntry book;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Text(
          book.title,
          style: theme.textTheme.titleMedium,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
        ),
        if (book.author != null && book.author!.isNotEmpty) ...[
          const SizedBox(height: 4),
          Text(
            book.author!,
            style: theme.textTheme.bodySmall?.copyWith(
              color: colorScheme.onSurfaceVariant,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
        if (book.category != null && book.category!.isNotEmpty) ...[
          const SizedBox(height: 6),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
            decoration: BoxDecoration(
              color: colorScheme.secondaryContainer,
              borderRadius: BorderRadius.circular(4),
            ),
            child: Text(
              book.category!,
              style: theme.textTheme.labelSmall?.copyWith(
                color: colorScheme.onSecondaryContainer,
              ),
            ),
          ),
        ],
      ],
    );
  }
}

/// 右侧：格式徽章 + 进度百分比
class _TrailingInfo extends StatelessWidget {
  const _TrailingInfo({
    required this.format,
    required this.progress,
    required this.colorScheme,
  });

  final String format;
  final double? progress;
  final ColorScheme colorScheme;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        // 格式徽章
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
          decoration: BoxDecoration(
            color: colorScheme.secondaryContainer,
            borderRadius: BorderRadius.circular(4),
          ),
          child: Text(
            format.toUpperCase(),
            style: theme.textTheme.labelSmall?.copyWith(
              color: colorScheme.onSecondaryContainer,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        // 进度百分比
        if (progress != null && progress! > 0) ...[
          const SizedBox(height: 8),
          Text(
            '${(progress! * 100).toInt()}%',
            style: theme.textTheme.bodySmall?.copyWith(
              color: colorScheme.primary,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ],
    );
  }
}
