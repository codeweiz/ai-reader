/// 书籍 Provider
///
/// 提供书籍列表、详情、搜索、分类筛选和视图模式的 Riverpod Provider。
/// 所有数据来自本地数据库，Stream 驱动自动更新。
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../database/database.dart';
import 'database_provider.dart';

/// 书库视图模式
enum LibraryViewMode { grid, list }

/// 书库视图模式 — 网格 / 列表
final libraryViewModeProvider = StateProvider<LibraryViewMode>(
  (ref) => LibraryViewMode.grid,
);

/// 书库搜索关键词
final librarySearchQueryProvider = StateProvider<String>((ref) => '');

/// 书库当前筛选分类（null 表示全部）
final libraryFilterCategoryProvider = StateProvider<String?>((ref) => null);

/// 书籍列表 — 监听本地数据库中所有未删除书籍
final bookListProvider = StreamProvider<List<BookEntry>>((ref) {
  return ref.watch(bookDaoProvider).watchAllActive();
});

/// 单本书籍详情 — 按 ID 查询
final bookDetailProvider = FutureProvider.family<BookEntry?, String>((ref, id) {
  return ref.watch(bookDaoProvider).getById(id);
});

/// 书籍章节列表 — 按书籍 ID 监听
final bookChaptersProvider =
    StreamProvider.family<List<BookChapterEntry>, String>((ref, bookId) {
      return ref.watch(bookChapterDaoProvider).watchChaptersByBookId(bookId);
    });

/// 书籍搜索结果 — 按关键词模糊匹配
final bookSearchProvider = FutureProvider.family<List<BookEntry>, String>((
  ref,
  query,
) {
  if (query.isEmpty) return Future.value([]);
  return ref.watch(bookDaoProvider).searchBooks(query);
});

/// 书籍去重分类列表
final bookCategoriesProvider = FutureProvider<List<String>>((ref) {
  return ref.watch(bookDaoProvider).getDistinctCategories();
});

/// 按分类筛选的书籍列表（null 分类返回全部）
final filteredBookListProvider = StreamProvider<List<BookEntry>>((ref) {
  final category = ref.watch(libraryFilterCategoryProvider);
  return ref.watch(bookDaoProvider).watchBooksByCategory(category);
});
