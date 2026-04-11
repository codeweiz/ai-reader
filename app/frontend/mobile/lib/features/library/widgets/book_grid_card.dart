/// 网格视图书籍卡片
///
/// M3 Card 风格，封面图 2:3 比例，底部书名+作者，
/// 可选阅读进度条。长按弹出操作菜单，点击跳转详情。
library;

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';

import '../../../database/database.dart';
import 'book_action_sheet.dart';

/// 网格视图书籍卡片 — M3 Card
///
/// [book] 书籍数据
/// [progress] 阅读进度（0.0~1.0），null 表示未开始阅读
/// [onDelete] 删除回调
class BookGridCard extends StatelessWidget {
  const BookGridCard({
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

    return Card(
      clipBehavior: Clip.antiAlias,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(
          color: colorScheme.outlineVariant.withValues(alpha: 0.5),
        ),
      ),
      child: InkWell(
        onTap: () => context.go('/books/${book.id}'),
        onLongPress: () {
          HapticFeedback.mediumImpact();
          showBookActionSheet(context: context, book: book, onDelete: onDelete);
        },
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // 封面区域（2:3 比例）
            Expanded(child: _BookCover(book: book)),
            // 书名 + 作者
            _BookInfo(book: book),
            // 阅读进度条
            if (progress != null && progress! > 0)
              _ProgressBar(progress: progress!),
          ],
        ),
      ),
    );
  }
}

/// 封面图展示
///
/// 有封面 URL 时加载网络图（带 placeholder），
/// 无封面时显示书名首字 + 渐变背景色。
class _BookCover extends StatelessWidget {
  const _BookCover({required this.book});

  final BookEntry book;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    if (book.coverUrl != null && book.coverUrl!.isNotEmpty) {
      return CachedNetworkImage(
        imageUrl: book.coverUrl!,
        fit: BoxFit.cover,
        placeholder: (_, __) =>
            _PlaceholderCover(title: book.title, colorScheme: colorScheme),
        errorWidget: (_, __, ___) =>
            _PlaceholderCover(title: book.title, colorScheme: colorScheme),
      );
    }

    return _PlaceholderCover(title: book.title, colorScheme: colorScheme);
  }
}

/// 无封面时的占位展示 — 书名首字 + 渐变背景
class _PlaceholderCover extends StatelessWidget {
  const _PlaceholderCover({required this.title, required this.colorScheme});

  final String title;
  final ColorScheme colorScheme;

  @override
  Widget build(BuildContext context) {
    final firstChar = title.isNotEmpty ? title.characters.first : '?';
    // 基于标题生成稳定的色相偏移
    final hueShift = (title.hashCode % 360).abs().toDouble();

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
        style: Theme.of(context).textTheme.headlineLarge?.copyWith(
          color: Colors.white,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }
}

/// 书名 + 作者信息区域
class _BookInfo extends StatelessWidget {
  const _BookInfo({required this.book});

  final BookEntry book;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 8, 8, 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            book.title,
            style: theme.textTheme.titleSmall,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
          if (book.author != null && book.author!.isNotEmpty) ...[
            const SizedBox(height: 2),
            Text(
              book.author!,
              style: theme.textTheme.bodySmall?.copyWith(
                color: colorScheme.onSurfaceVariant,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ],
      ),
    );
  }
}

/// 阅读进度条
class _ProgressBar extends StatelessWidget {
  const _ProgressBar({required this.progress});

  final double progress;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 0, 8, 8),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(2),
        child: LinearProgressIndicator(
          value: progress,
          minHeight: 3,
          backgroundColor: colorScheme.surfaceContainerHighest,
          valueColor: AlwaysStoppedAnimation(colorScheme.primary),
        ),
      ),
    );
  }
}
