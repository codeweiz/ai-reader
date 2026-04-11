/// Service Provider
///
/// 提供各业务 Service 的 Riverpod Provider。
/// Service 通过构造器注入 DAO，Provider 自动从 daoProvider 获取依赖。
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../services/book_service.dart';
import '../services/note_service.dart';
import '../services/reading_service.dart';
import '../services/vocabulary_service.dart';
import 'database_provider.dart';

/// 书籍服务 Provider
final bookServiceProvider = Provider<BookService>((ref) {
  return BookService(
    bookDao: ref.watch(bookDaoProvider),
    bookChapterDao: ref.watch(bookChapterDaoProvider),
  );
});

/// 阅读服务 Provider
final readingServiceProvider = Provider<ReadingService>((ref) {
  return ReadingService(
    readingProgressDao: ref.watch(readingProgressDaoProvider),
    bookmarkDao: ref.watch(bookmarkDaoProvider),
  );
});

/// 笔记服务 Provider
final noteServiceProvider = Provider<NoteService>((ref) {
  return NoteService(noteDao: ref.watch(noteDaoProvider));
});

/// 生词本服务 Provider
final vocabularyServiceProvider = Provider<VocabularyService>((ref) {
  return VocabularyService(vocabularyDao: ref.watch(vocabularyDaoProvider));
});
