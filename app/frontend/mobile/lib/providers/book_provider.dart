/// 书籍 Provider
///
/// 提供书籍列表、详情和章节的 Riverpod Provider。
/// 所有数据来自本地数据库，Stream 驱动自动更新。
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../database/database.dart';
import 'database_provider.dart';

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
