/// Service Provider
///
/// 提供各业务 Service 的 Riverpod Provider。
/// Service 通过构造器注入 DAO，Provider 自动从 daoProvider 获取依赖。
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../services/ai_service.dart';
import '../services/book_service.dart';
import '../services/import_service.dart';
import '../services/note_service.dart';
import '../services/reading_service.dart';
import '../services/tts_service.dart';
import '../services/vocabulary_service.dart';
import '../services/voice_preference_service.dart';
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

/// 导入服务 Provider
final importServiceProvider = Provider<ImportService>((ref) {
  return ImportService(
    bookDao: ref.watch(bookDaoProvider),
    bookChapterDao: ref.watch(bookChapterDaoProvider),
  );
});

/// AI 服务 Provider
final aiServiceProvider = Provider<AiService>((ref) => AiService());

/// TTS 语音播报服务 Provider
///
/// 当前使用系统 TTS 引擎，后续替换为火山引擎豆包 TTS。
final ttsServiceProvider = Provider<TtsService>((ref) {
  return TtsService();
});

/// 音色偏好服务 Provider
///
/// 使用 Hive KV 存储用户的朗读音色偏好。
/// 支持按书籍维度和全局维度存储。
final voicePreferenceServiceProvider = Provider<VoicePreferenceService>((ref) {
  return VoicePreferenceService();
});
