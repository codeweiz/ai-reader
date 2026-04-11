/// 书籍详情页
///
/// 展示书籍元数据、作者传略、阅读统计和 AI 索引状态。
/// 从书库列表点击书籍卡片进入。
library;

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

/// 书籍详情 — 深入了解一本书
class BookDetailScreen extends StatelessWidget {
  const BookDetailScreen({super.key, required this.bookId});

  /// 书籍 ID（路由参数）
  final String bookId;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('书籍详情'),
        actions: [
          IconButton(
            onPressed: () {
              // 后续实现：更多操作（编辑、分享、删除）
            },
            icon: const Icon(Icons.more_vert),
          ),
        ],
      ),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 32.0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // 封面占位
              Container(
                width: 160,
                height: 220,
                decoration: BoxDecoration(
                  color: colorScheme.surfaceContainerHighest,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  Icons.menu_book_outlined,
                  size: 48,
                  color: colorScheme.onSurface.withValues(alpha: 0.3),
                ),
              ),
              const SizedBox(height: 24),
              Text('书籍 $bookId', style: theme.textTheme.headlineSmall),
              const SizedBox(height: 8),
              Text(
                '详情页面正在搭建中',
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: colorScheme.onSurface.withValues(alpha: 0.5),
                ),
              ),
            ],
          ),
        ),
      ),
      // 开始阅读按钮
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: FilledButton.icon(
            onPressed: () => context.push('/reader/$bookId'),
            icon: const Icon(Icons.auto_stories),
            label: const Text('开始阅读'),
          ),
        ),
      ),
    );
  }
}
