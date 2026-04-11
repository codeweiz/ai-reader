/// 书籍封面大图
///
/// 支持网络图片（CachedNetworkImage）和占位渐变（书名首字 + HSL 渐变）。
/// 用于 SliverAppBar 的 FlexibleSpaceBar 背景。
library;

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

import '../../../database/database.dart';

/// 封面大图 — 支持网络图和占位渐变
///
/// [book] 书籍数据
class BookCoverHero extends StatelessWidget {
  const BookCoverHero({super.key, required this.book});

  final BookEntry book;

  @override
  Widget build(BuildContext context) {
    if (book.coverUrl != null && book.coverUrl!.isNotEmpty) {
      return CachedNetworkImage(
        imageUrl: book.coverUrl!,
        fit: BoxFit.cover,
        placeholder: (_, __) => _PlaceholderCover(title: book.title),
        errorWidget: (_, __, ___) => _PlaceholderCover(title: book.title),
      );
    }
    return _PlaceholderCover(title: book.title);
  }
}

/// 无封面占位 — 书名首字 + 渐变背景
class _PlaceholderCover extends StatelessWidget {
  const _PlaceholderCover({required this.title});

  final String title;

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
        style: Theme.of(context).textTheme.displayLarge?.copyWith(
          color: Colors.white,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }
}
