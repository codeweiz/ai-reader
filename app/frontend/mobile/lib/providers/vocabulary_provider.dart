/// 生词本 Provider
///
/// 提供全局生词列表和待复习队列的 Riverpod Provider。
/// 数据来自本地数据库，Stream/Future 驱动自动更新。
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../database/database.dart';
import 'database_provider.dart';

/// 全局生词本 — 所有书籍的生词，按创建时间倒序
final allVocabularyProvider = StreamProvider<List<VocabularyEntry>>((ref) {
  return ref.watch(vocabularyDaoProvider).watchAllVocabulary();
});

/// 待复习生词队列 — nextReviewAt <= 当前时间
final reviewQueueProvider = FutureProvider<List<VocabularyEntry>>((ref) {
  return ref.watch(vocabularyDaoProvider).getWordsForReview();
});
