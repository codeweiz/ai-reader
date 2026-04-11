/// 继续阅读横向滚动列表
///
/// 展示用户最近阅读的书籍，按最后阅读时间倒序排列。
/// 横向滚动卡片，每张卡片显示封面缩略图、书名和阅读进度百分比。
/// 无阅读记录时整个区域不显示。
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../database/database.dart';
import '../../../providers/book_provider.dart';
import '../../../providers/reading_provider.dart';

/// 继续阅读区域 — 横向卡片列表
///
/// 连接 [continueReadingProvider] 获取阅读进度列表，
/// 并通过 [bookDetailProvider] 关联书籍元数据。
/// 空列表时返回 SizedBox.shrink()，不占空间。
class ContinueReadingList extends ConsumerWidget {
  const ContinueReadingList({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final progressAsync = ref.watch(continueReadingProvider);

    return progressAsync.when(
      data: (progressList) {
        if (progressList.isEmpty) return const SizedBox.shrink();
        return _ContinueReadingSection(progressList: progressList);
      },
      loading: () => const SizedBox.shrink(),
      error: (_, __) => const SizedBox.shrink(),
    );
  }
}

/// 继续阅读区段 — 标题 + 横向滚动列表
class _ContinueReadingSection extends StatelessWidget {
  const _ContinueReadingSection({required this.progressList});

  final List<ReadingProgressEntry> progressList;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // 区段标题
        Padding(
          padding: const EdgeInsets.fromLTRB(24, 24, 24, 12),
          child: Text('继续阅读', style: theme.textTheme.titleMedium),
        ),
        // 横向滚动卡片列表
        SizedBox(
          height: 140,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 24),
            itemCount: progressList.length,
            separatorBuilder: (_, __) => const SizedBox(width: 12),
            itemBuilder: (context, index) {
              return _ContinueReadingCard(progress: progressList[index]);
            },
          ),
        ),
      ],
    );
  }
}

/// 单张继续阅读卡片 — 关联书籍元数据
class _ContinueReadingCard extends ConsumerWidget {
  const _ContinueReadingCard({required this.progress});

  final ReadingProgressEntry progress;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final bookAsync = ref.watch(bookDetailProvider(progress.bookId));

    return bookAsync.when(
      data: (book) {
        if (book == null) return const SizedBox.shrink();
        return _BookProgressCard(book: book, progress: progress);
      },
      loading: () => const SizedBox(
        width: 200,
        child: Center(child: CircularProgressIndicator(strokeWidth: 2)),
      ),
      error: (_, __) => const SizedBox.shrink(),
    );
  }
}

/// 书籍进度卡片 — 封面 + 书名 + 进度
class _BookProgressCard extends StatelessWidget {
  const _BookProgressCard({required this.book, required this.progress});

  final BookEntry book;
  final ReadingProgressEntry progress;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final progressPercent = (progress.currentPosition * 100).toInt();

    return SizedBox(
      width: 200,
      child: Card(
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () => context.push('/reader/${book.id}'),
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                // 封面缩略图
                _MiniCover(book: book),
                const SizedBox(width: 12),
                // 书名 + 进度
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        book.title,
                        style: theme.textTheme.titleSmall,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 8),
                      // 进度条
                      ClipRRect(
                        borderRadius: BorderRadius.circular(2),
                        child: LinearProgressIndicator(
                          value: progress.currentPosition,
                          minHeight: 4,
                          backgroundColor: colorScheme.surfaceContainerHighest,
                          valueColor: AlwaysStoppedAnimation(
                            colorScheme.primary,
                          ),
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '已读 $progressPercent%',
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: colorScheme.onSurface.withValues(alpha: 0.5),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// 卡片中的迷你封面
class _MiniCover extends StatelessWidget {
  const _MiniCover({required this.book});

  final BookEntry book;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final firstChar = book.title.isNotEmpty ? book.title.characters.first : '?';
    final hueShift = (book.title.hashCode % 360).abs().toDouble();

    return Container(
      width: 56,
      height: 80,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(6),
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
