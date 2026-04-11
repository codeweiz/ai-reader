/// Service Provider 测试
///
/// 验证 Service Provider 的依赖注入链正确工作。
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:ai_reader/database/database.dart';
import 'package:ai_reader/providers/database_provider.dart';
import 'package:ai_reader/providers/service_provider.dart';
import 'package:ai_reader/services/book_service.dart';
import 'package:ai_reader/services/note_service.dart';
import 'package:ai_reader/services/reading_service.dart';
import 'package:ai_reader/services/vocabulary_service.dart';
import 'package:ai_reader/services/voice_preference_service.dart';

void main() {
  late AppDatabase db;
  late ProviderContainer container;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    container = ProviderContainer(
      overrides: [databaseProvider.overrideWithValue(db)],
    );
  });

  tearDown(() async {
    container.dispose();
    await db.close();
  });

  group('Service Providers', () {
    test('bookServiceProvider 应返回 BookService 实例', () {
      expect(container.read(bookServiceProvider), isA<BookService>());
    });

    test('readingServiceProvider 应返回 ReadingService 实例', () {
      expect(container.read(readingServiceProvider), isA<ReadingService>());
    });

    test('noteServiceProvider 应返回 NoteService 实例', () {
      expect(container.read(noteServiceProvider), isA<NoteService>());
    });

    test('vocabularyServiceProvider 应返回 VocabularyService 实例', () {
      expect(
        container.read(vocabularyServiceProvider),
        isA<VocabularyService>(),
      );
    });

    test('voicePreferenceServiceProvider 应返回 VoicePreferenceService 实例', () {
      expect(
        container.read(voicePreferenceServiceProvider),
        isA<VoicePreferenceService>(),
      );
    });
  });
}
