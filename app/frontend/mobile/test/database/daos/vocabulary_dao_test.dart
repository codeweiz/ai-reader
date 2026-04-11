/// VocabularyDao 单元测试
///
/// 使用 NativeDatabase.memory() 内存数据库测试所有 DAO 方法。
import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:flutter_test/flutter_test.dart';

import 'package:ai_reader/database/database.dart';
import 'package:ai_reader/database/daos/vocabulary_dao.dart';

import '../engine/test_helpers.dart';

void main() {
  late AppDatabase db;
  late VocabularyDao dao;

  setUp(() {
    db = createTestDatabase();
    dao = VocabularyDao(db);
  });

  tearDown(() async {
    await db.close();
  });

  group('VocabularyDao', () {
    test('插入生词后应能查询到', () async {
      await dao.upsert(testVocabulary());

      final all = await dao.getAllActive();

      expect(all, hasLength(1));
      expect(all.first.word, 'ephemeral');
      expect(all.first.masteryLevel, 'new');
    });

    test('按书籍 ID 查询应返回匹配生词', () async {
      await dao.upsert(testVocabulary(id: 'v-1', bookId: 'book-a'));
      await dao.upsert(testVocabulary(id: 'v-2', bookId: 'book-b'));

      final result = await dao.getVocabularyByBookId('book-a');

      expect(result, hasLength(1));
      expect(result.first.bookId, 'book-a');
    });

    test('getWordsForReview 应返回到期的复习词', () async {
      final past = DateTime.now().subtract(const Duration(hours: 1));
      final future = DateTime.now().add(const Duration(days: 7));

      await dao.upsert(testVocabulary(id: 'v-due', word: 'due'));
      // 手动设置 nextReviewAt
      await dao.updateMastery('v-due', 'learning', 1, past);

      await dao.upsert(testVocabulary(id: 'v-later', word: 'later'));
      await dao.updateMastery('v-later', 'learning', 1, future);

      final review = await dao.getWordsForReview();

      expect(review, hasLength(1));
      expect(review.first.word, 'due');
    });

    test('updateMastery 应更新掌握度和复习次数', () async {
      await dao.upsert(testVocabulary(id: 'v-1'));

      final nextReview = DateTime.now().add(const Duration(days: 2));
      await dao.updateMastery('v-1', 'learning', 2, nextReview);

      final updated = await dao.getById('v-1');
      expect(updated, isNotNull);
      expect(updated!.masteryLevel, 'learning');
      expect(updated.reviewCount, 2);
      expect(updated.nextReviewAt, isNotNull);
      expect(updated.needsSync, isTrue);
    });

    test('updateMastery 设置 nextReviewAt 为 null 应生效', () async {
      await dao.upsert(testVocabulary(id: 'v-1'));
      await dao.updateMastery('v-1', 'mastered', 5, null);

      final updated = await dao.getById('v-1');
      expect(updated!.masteryLevel, 'mastered');
      expect(updated.nextReviewAt, isNull);
    });

    test('watchAllVocabulary 应在数据变化时发出新事件', () async {
      final stream = dao.watchAllVocabulary();

      expect(await stream.first, isEmpty);

      await dao.upsert(testVocabulary());
      final after = await stream.first;
      expect(after, hasLength(1));
    });

    test('软删除后应从 getVocabularyByBookId 消失', () async {
      await dao.upsert(testVocabulary(id: 'v-del', bookId: 'book-a'));

      await dao.softDelete('v-del');

      final result = await dao.getVocabularyByBookId('book-a');
      expect(result, isEmpty);
    });
  });
}
