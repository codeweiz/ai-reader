/// 笔记 Provider
///
/// 提供按书籍查询笔记的 Riverpod Provider。
/// 数据来自本地数据库，Stream 驱动自动更新。
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../database/database.dart';
import 'database_provider.dart';

/// 按书籍 ID 监听笔记列表
final bookNotesProvider = StreamProvider.family<List<NoteEntry>, String>((
  ref,
  bookId,
) {
  return ref.watch(noteDaoProvider).watchNotesByBookId(bookId);
});
