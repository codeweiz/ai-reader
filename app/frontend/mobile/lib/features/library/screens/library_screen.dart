/// 书库页面
///
/// 展示用户的书籍收藏，支持网格/列表视图切换、
/// 搜索和分类筛选。空状态使用情感化文案引导用户开始阅读。
library;

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants.dart';
import '../../../database/database.dart';
import '../../../providers/book_provider.dart';
import '../../../providers/database_provider.dart';
import '../../../providers/reading_provider.dart';
import '../../../providers/service_provider.dart';
import '../../../router/app_router.dart';
import '../../../services/import_service.dart';
import '../../../widgets/empty_state.dart';
import '../widgets/book_grid_card.dart';
import '../widgets/book_list_tile.dart';
import '../widgets/category_filter_bar.dart';

/// 书库 — 你的个人书架
class LibraryScreen extends ConsumerStatefulWidget {
  const LibraryScreen({super.key});

  @override
  ConsumerState<LibraryScreen> createState() => _LibraryScreenState();
}

class _LibraryScreenState extends ConsumerState<LibraryScreen> {
  bool _isSearching = false;
  final _searchController = TextEditingController();
  Timer? _debounceTimer;

  @override
  void dispose() {
    _searchController.dispose();
    _debounceTimer?.cancel();
    super.dispose();
  }

  void _onSearchChanged(String query) {
    _debounceTimer?.cancel();
    _debounceTimer = Timer(const Duration(milliseconds: 300), () {
      ref.read(librarySearchQueryProvider.notifier).state = query;
    });
  }

  void _toggleSearch() {
    setState(() {
      _isSearching = !_isSearching;
      if (!_isSearching) {
        _searchController.clear();
        ref.read(librarySearchQueryProvider.notifier).state = '';
      }
    });
  }

  void _toggleViewMode() {
    final current = ref.read(libraryViewModeProvider);
    ref
        .read(libraryViewModeProvider.notifier)
        .state = current == LibraryViewMode.grid
        ? LibraryViewMode.list
        : LibraryViewMode.grid;
  }

  Future<void> _deleteBook(String bookId) async {
    await ref.read(bookDaoProvider).softDelete(bookId);
  }

  /// 导入 EPUB 书籍
  Future<void> _importBook() async {
    final importService = ref.read(importServiceProvider);

    // 提示开始导入
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('正在认真整理你的新书'),
          duration: Duration(seconds: 2),
        ),
      );
    }

    try {
      final result = await importService.pickAndImport();

      if (result == null) {
        // 用户取消了文件选择
        if (mounted) {
          ScaffoldMessenger.of(context).hideCurrentSnackBar();
        }
        return;
      }

      if (mounted) {
        ScaffoldMessenger.of(context).hideCurrentSnackBar();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('新书已到书架: ${result.title}'),
            action: SnackBarAction(
              label: '查看',
              onPressed: () => context.push('/books/${result.bookId}'),
            ),
          ),
        );
      }
    } on ImportException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).hideCurrentSnackBar();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('这本书暂时打不开，换一本试试？\n${e.message}'),
            duration: const Duration(seconds: 4),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).hideCurrentSnackBar();
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('这本书暂时打不开，换一本试试？'),
            duration: Duration(seconds: 3),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final searchQuery = ref.watch(librarySearchQueryProvider);
    final isSearchActive = searchQuery.isNotEmpty;

    return Scaffold(
      appBar: _buildAppBar(context),
      body: isSearchActive
          ? _SearchResults(query: searchQuery, onDelete: _deleteBook)
          : _LibraryBody(onDelete: _deleteBook),
    );
  }

  PreferredSizeWidget _buildAppBar(BuildContext context) {
    final viewMode = ref.watch(libraryViewModeProvider);

    if (_isSearching) {
      return AppBar(
        leading: IconButton(
          onPressed: _toggleSearch,
          icon: const Icon(Icons.arrow_back),
        ),
        title: TextField(
          controller: _searchController,
          autofocus: true,
          onChanged: _onSearchChanged,
          decoration: const InputDecoration(
            hintText: '搜索书名或作者...',
            border: InputBorder.none,
          ),
        ),
        actions: [
          if (_searchController.text.isNotEmpty)
            IconButton(
              onPressed: () {
                _searchController.clear();
                ref.read(librarySearchQueryProvider.notifier).state = '';
              },
              icon: const Icon(Icons.close),
            ),
        ],
      );
    }

    return AppBar(
      title: const Text('书库'),
      actions: [
        IconButton(
          onPressed: _importBook,
          icon: const Icon(Icons.add_rounded),
          tooltip: '导入书籍',
        ),
        IconButton(
          onPressed: _toggleSearch,
          icon: const Icon(Icons.search),
          tooltip: '搜索书籍',
        ),
        IconButton(
          onPressed: _toggleViewMode,
          icon: Icon(
            viewMode == LibraryViewMode.grid
                ? Icons.view_list_rounded
                : Icons.grid_view_rounded,
          ),
          tooltip: viewMode == LibraryViewMode.grid ? '列表视图' : '网格视图',
        ),
      ],
    );
  }
}

/// 书库主体内容（带分类筛选）
class _LibraryBody extends ConsumerWidget {
  const _LibraryBody({required this.onDelete});

  final Future<void> Function(String) onDelete;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final booksAsync = ref.watch(filteredBookListProvider);

    return Column(
      children: [
        const CategoryFilterBar(),
        Expanded(
          child: booksAsync.when(
            data: (books) => books.isEmpty
                ? _buildEmptyState(context)
                : _BookListContent(books: books, onDelete: onDelete),
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (error, _) => Center(child: Text('出了点小问题，再试一次吧')),
          ),
        ),
      ],
    );
  }

  Widget _buildEmptyState(BuildContext context) {
    return EmptyState(
      icon: Icons.auto_stories,
      message: '你的阅读之旅，从第一本书开始',
      actionLabel: '告诉 AI 你想读什么',
      onAction: () => context.go(AppRoutes.ai),
    );
  }
}

/// 搜索结果列表
class _SearchResults extends ConsumerWidget {
  const _SearchResults({required this.query, required this.onDelete});

  final String query;
  final Future<void> Function(String) onDelete;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final resultsAsync = ref.watch(bookSearchProvider(query));

    return resultsAsync.when(
      data: (books) {
        if (books.isEmpty) {
          return EmptyState(
            icon: Icons.search_off_rounded,
            message: '没有找到相关书籍\n换个关键词试试？',
          );
        }
        return _BookListContent(books: books, onDelete: onDelete);
      },
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (_, __) => const Center(child: Text('搜索出了点问题')),
    );
  }
}

/// 书籍列表/网格内容 — 根据视图模式切换
class _BookListContent extends ConsumerWidget {
  const _BookListContent({required this.books, required this.onDelete});

  final List<BookEntry> books;
  final Future<void> Function(String) onDelete;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final viewMode = ref.watch(libraryViewModeProvider);

    if (viewMode == LibraryViewMode.list) {
      return ListView.separated(
        padding: const EdgeInsets.symmetric(vertical: 8),
        itemCount: books.length,
        separatorBuilder: (_, __) => const Divider(height: 1, indent: 88),
        itemBuilder: (context, index) {
          final book = books[index];
          return _BookListItemWithProgress(
            book: book,
            onDelete: () => onDelete(book.id),
          );
        },
      );
    }

    return GridView.builder(
      padding: const EdgeInsets.all(16),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: kLibraryGridColumns,
        childAspectRatio: 0.55,
        crossAxisSpacing: 12,
        mainAxisSpacing: 12,
      ),
      itemCount: books.length,
      itemBuilder: (context, index) {
        final book = books[index];
        return _BookGridItemWithProgress(
          book: book,
          onDelete: () => onDelete(book.id),
        );
      },
    );
  }
}

/// 网格卡片 — 自动关联阅读进度
class _BookGridItemWithProgress extends ConsumerWidget {
  const _BookGridItemWithProgress({required this.book, required this.onDelete});

  final BookEntry book;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final progressAsync = ref.watch(readingProgressProvider(book.id));
    final progress = progressAsync.valueOrNull?.currentPosition;

    return BookGridCard(book: book, progress: progress, onDelete: onDelete);
  }
}

/// 列表条目 — 自动关联阅读进度
class _BookListItemWithProgress extends ConsumerWidget {
  const _BookListItemWithProgress({required this.book, required this.onDelete});

  final BookEntry book;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final progressAsync = ref.watch(readingProgressProvider(book.id));
    final progress = progressAsync.valueOrNull?.currentPosition;

    return BookListTile(book: book, progress: progress, onDelete: onDelete);
  }
}
