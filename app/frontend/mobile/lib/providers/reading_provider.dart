/// 阅读 Provider
///
/// 提供阅读进度、书签和"继续阅读"列表的 Riverpod Provider。
/// 所有数据来自本地数据库，Stream 驱动自动更新。
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../database/database.dart';
import 'database_provider.dart';

/// 单本书籍的阅读进度 — 按书籍 ID 监听
final readingProgressProvider =
    StreamProvider.family<ReadingProgressEntry?, String>((ref, bookId) {
      return ref
          .watch(readingProgressDaoProvider)
          .watchProgressByBookId(bookId);
    });

/// 单本书籍的书签列表 — 按书籍 ID 监听
final bookmarksProvider = StreamProvider.family<List<BookmarkEntry>, String>((
  ref,
  bookId,
) {
  return ref.watch(bookmarkDaoProvider).watchBookmarksByBookId(bookId);
});

/// "继续阅读"列表 — 按最后阅读时间倒序
final continueReadingProvider = StreamProvider<List<ReadingProgressEntry>>((
  ref,
) {
  return ref.watch(readingProgressDaoProvider).watchAllActiveProgress();
});
