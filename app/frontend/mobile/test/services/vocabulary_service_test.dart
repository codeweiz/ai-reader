/// VocabularyService 单元测试
///
/// 使用内存数据库测试生词保存、复习和删除逻辑。
import 'package:flutter_test/flutter_test.dart';

import 'package:ai_reader/database/database.dart';
import 'package:ai_reader/database/daos/vocabulary_dao.dart';
import 'package:ai_reader/services/vocabulary_service.dart';

import '../database/engine/test_helpers.dart';

void main() {
  late AppDatabase db;
  late VocabularyDao vocabDao;
  late VocabularyService service;

  setUp(() {
    db = createTestDatabase();
    vocabDao = VocabularyDao(db);
    service = VocabularyService(vocabularyDao: vocabDao);
  });

  tearDown(() async {
    await db.close();
  });

  group('VocabularyService', () {
    test('saveWord 应保存生词到数据库', () async {
      await service.saveWord(
        'book-1',
        'serendipity',
        contextSentence: 'A serendipitous discovery.',
        chapterIndex: 3,
        position: 0.42,
      );

      final words = await vocabDao.getVocabularyByBookId('book-1');

      expect(words, hasLength(1));
      expect(words.first.word, 'serendipity');
      expect(words.first.contextSentence, 'A serendipitous discovery.');
      expect(words.first.chapterIndex, 3);
      expect(words.first.masteryLevel, 'new');
    });

    test('recordReview 记住时应提升掌握度', () async {
      await service.saveWord('book-1', 'ephemeral');
      final words = await vocabDao.getVocabularyByBookId('book-1');
      final wordId = words.first.id;

      // 复习一次
      await service.recordReview(wordId, true);

      final updated = await vocabDao.getById(wordId);
      expect(updated!.reviewCount, 1);
      expect(updated.masteryLevel, 'learning');
      expect(updated.nextReviewAt, isNotNull);
    });

    test('recordReview 连续记住 3 次应升级为 familiar', () async {
      await service.saveWord('book-1', 'ubiquitous');
      final words = await vocabDao.getVocabularyByBookId('book-1');
      final wordId = words.first.id;

      await service.recordReview(wordId, true); // 1 → learning
      await service.recordReview(wordId, true); // 2 → learning
      await service.recordReview(wordId, true); // 3 → familiar

      final updated = await vocabDao.getById(wordId);
      expect(updated!.reviewCount, 3);
      expect(updated.masteryLevel, 'familiar');
    });

    test('recordReview 连续记住 5 次应升级为 mastered', () async {
      await service.saveWord('book-1', 'paradox');
      final words = await vocabDao.getVocabularyByBookId('book-1');
      final wordId = words.first.id;

      for (var i = 0; i < 5; i++) {
        await service.recordReview(wordId, true);
      }

      final updated = await vocabDao.getById(wordId);
      expect(updated!.reviewCount, 5);
      expect(updated.masteryLevel, 'mastered');
    });

    test('recordReview 忘记时应重置复习进度', () async {
      await service.saveWord('book-1', 'quixotic');
      final words = await vocabDao.getVocabularyByBookId('book-1');
      final wordId = words.first.id;

      // 先记住两次
      await service.recordReview(wordId, true);
      await service.recordReview(wordId, true);
      // 忘记
      await service.recordReview(wordId, false);

      final updated = await vocabDao.getById(wordId);
      expect(updated!.reviewCount, 0);
      expect(updated.masteryLevel, 'new');
    });

    test('getReviewQueue 应返回到期的复习词', () async {
      await service.saveWord('book-1', 'word1');
      final words = await vocabDao.getVocabularyByBookId('book-1');
      final wordId = words.first.id;

      // 设置 nextReviewAt 为过去时间
      final past = DateTime.now().subtract(const Duration(hours: 1));
      await vocabDao.updateMastery(wordId, 'learning', 1, past);

      final queue = await service.getReviewQueue();
      expect(queue, hasLength(1));
      expect(queue.first.word, 'word1');
    });

    test('deleteWord 应软删除生词', () async {
      await service.saveWord('book-1', 'obsolete');
      final words = await vocabDao.getVocabularyByBookId('book-1');
      final wordId = words.first.id;

      await service.deleteWord(wordId);

      final remaining = await vocabDao.getVocabularyByBookId('book-1');
      expect(remaining, isEmpty);
    });

    test('recordReview 对不存在的 ID 应无异常', () async {
      // 不应抛出异常
      await service.recordReview('nonexistent', true);
    });
  });
}
