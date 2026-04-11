/// 书籍详情页
///
/// CustomScrollView + SliverAppBar（折叠式大封面）布局。
/// 展示书籍元数据、操作按钮、目录列表、阅读统计，
/// 以及底部的删除操作。从书库列表点击书籍卡片进入。
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../database/database.dart';
import '../../../providers/book_provider.dart';
import '../../../providers/reading_provider.dart';
import '../../../providers/database_provider.dart';
import '../../../providers/note_provider.dart';
import '../../../providers/service_provider.dart';
import '../widgets/book_info_section.dart';
import '../widgets/book_action_buttons.dart';
import '../widgets/book_cover_hero.dart';
import '../widgets/chapter_list_section.dart';
import '../widgets/pdf_convert_dialog.dart';
import '../widgets/reading_stats_section.dart';

/// 书籍详情 — 深入了解一本书
class BookDetailScreen extends ConsumerWidget {
  const BookDetailScreen({super.key, required this.bookId});

  /// 书籍 ID（路由参数）
  final String bookId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final bookAsync = ref.watch(bookDetailProvider(bookId));

    return bookAsync.when(
      data: (book) {
        if (book == null) {
          return _BookNotFound(bookId: bookId);
        }
        return _BookDetailBody(bookId: bookId, book: book);
      },
      loading: () =>
          const Scaffold(body: Center(child: CircularProgressIndicator())),
      error: (error, stack) => Scaffold(
        appBar: AppBar(),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(32),
            child: Text(
              '加载失败了，请返回重试',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// 书籍未找到时的空状态
class _BookNotFound extends StatelessWidget {
  const _BookNotFound({required this.bookId});

  final String bookId;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.menu_book_outlined,
                size: 64,
                color: theme.colorScheme.onSurface.withValues(alpha: 0.3),
              ),
              const SizedBox(height: 16),
              Text('这本书似乎不在书架上了', style: theme.textTheme.bodyLarge),
            ],
          ),
        ),
      ),
    );
  }
}

/// 书籍详情主体内容
class _BookDetailBody extends ConsumerWidget {
  const _BookDetailBody({required this.bookId, required this.book});

  final String bookId;
  final BookEntry book;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final chaptersAsync = ref.watch(bookChaptersProvider(bookId));
    final progressAsync = ref.watch(readingProgressProvider(bookId));
    final bookmarksAsync = ref.watch(bookmarksProvider(bookId));
    final notesAsync = ref.watch(bookNotesProvider(bookId));

    return Scaffold(
      body: CustomScrollView(
        slivers: [
          // 折叠式大封面 AppBar
          _buildSliverAppBar(context),
          // 内容区
          SliverToBoxAdapter(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // 书籍信息区
                BookInfoSection(book: book),
                const Divider(indent: 16, endIndent: 16),
                // 操作按钮区
                BookActionButtons(
                  bookId: bookId,
                  progress: progressAsync.valueOrNull,
                  bookmarkCount: bookmarksAsync.valueOrNull?.length ?? 0,
                  noteCount: notesAsync.valueOrNull?.length ?? 0,
                ),
                // PDF 转 EPUB 按钮（仅 PDF 格式显示）
                if (book.format.toLowerCase() == 'pdf')
                  _PdfConvertButton(bookId: bookId, book: book),
                const Divider(indent: 16, endIndent: 16),
                // 阅读统计区
                ReadingStatsSection(progress: progressAsync.valueOrNull),
                // 目录区
                chaptersAsync.when(
                  data: (chapters) =>
                      ChapterListSection(bookId: bookId, chapters: chapters),
                  loading: () => const Padding(
                    padding: EdgeInsets.all(24),
                    child: Center(child: CircularProgressIndicator()),
                  ),
                  error: (_, __) => Padding(
                    padding: const EdgeInsets.all(24),
                    child: Center(
                      child: Text(
                        '目录加载失败',
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ),
                  ),
                ),
                const Divider(indent: 16, endIndent: 16),
                // 危险操作区
                _buildDeleteButton(context, ref),
                // 底部安全距离
                const SizedBox(height: 32),
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// 折叠式 SliverAppBar — 大封面
  SliverAppBar _buildSliverAppBar(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return SliverAppBar(
      expandedHeight: 300,
      pinned: true,
      flexibleSpace: FlexibleSpaceBar(
        title: Text(
          book.title,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(color: colorScheme.onSurface, fontSize: 16),
        ),
        background: BookCoverHero(book: book),
      ),
      actions: [
        IconButton(
          onPressed: () {
            // 后续实现：更多操作
          },
          icon: const Icon(Icons.more_vert),
        ),
      ],
    );
  }

  /// 删除按钮
  Widget _buildDeleteButton(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Center(
        child: TextButton.icon(
          onPressed: () => _showDeleteConfirmation(context, ref),
          icon: Icon(Icons.delete_outline, color: colorScheme.error),
          label: Text(
            '删除书籍',
            style: theme.textTheme.labelLarge?.copyWith(
              color: colorScheme.error,
            ),
          ),
        ),
      ),
    );
  }

  /// 删除确认弹窗
  void _showDeleteConfirmation(BuildContext context, WidgetRef ref) {
    showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('确认删除'),
        content: const Text('删除后书籍将从书架移除，但不会影响本地文件。'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('再想想'),
          ),
          FilledButton(
            onPressed: () {
              Navigator.of(dialogContext).pop(true);
            },
            child: const Text('确认删除'),
          ),
        ],
      ),
    ).then((confirmed) {
      if (confirmed == true && context.mounted) {
        ref.read(bookDaoProvider).softDelete(bookId);
        context.pop();
      }
    });
  }
}

/// PDF 转 EPUB 操作按钮
///
/// 仅在书籍格式为 PDF 时显示。
/// 点击后弹出转换进度对话框。
class _PdfConvertButton extends ConsumerWidget {
  const _PdfConvertButton({required this.bookId, required this.book});

  final String bookId;
  final BookEntry book;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      child: SizedBox(
        width: double.infinity,
        child: FilledButton.tonal(
          onPressed: () => _startPdfConversion(context, ref),
          style: FilledButton.styleFrom(
            backgroundColor: colorScheme.tertiaryContainer,
            foregroundColor: colorScheme.onTertiaryContainer,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.auto_awesome,
                size: 18,
                color: colorScheme.onTertiaryContainer,
              ),
              const SizedBox(width: 8),
              const Text('AI 转换为 EPUB'),
            ],
          ),
        ),
      ),
    );
  }

  /// 启动 PDF 转 EPUB 对话框
  void _startPdfConversion(BuildContext context, WidgetRef ref) {
    final aiService = ref.read(aiServiceProvider);

    showDialog<List<dynamic>>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => PdfConvertDialog(
        bookId: bookId,
        pdfPath: book.filePath,
        totalPages: book.totalChapters > 0 ? book.totalChapters : 10,
        aiService: aiService,
      ),
    ).then((result) {
      if (result != null && result.isNotEmpty && context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('转换完成，共解析 ${result.length} 页'),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    });
  }
}
