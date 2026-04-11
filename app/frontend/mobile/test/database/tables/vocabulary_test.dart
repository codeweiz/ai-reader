/// VocabularyEntries 表定义测试
///
/// 使用 NativeDatabase.memory() 内存数据库验证生词本表的基本 CRUD 操作、
/// 默认值和 nullable 字段行为。
import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:ai_reader/database/database.dart';

/// SQLite 存储 DateTime 精度为秒，测试中使用整秒 DateTime 避免精度丢失
DateTime _sec(int y, int m, int d, [int h = 0, int mi = 0, int s = 0]) =>
    DateTime(y, m, d, h, mi, s);

void main() {
  late AppDatabase db;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
  });

  tearDown(() async {
    await db.close();
  });

  group('VocabularyEntries 表', () {
    test('插入生词后应能读取回来', () async {
      final now = _sec(2024, 6, 15, 10, 30, 0);
      await db
          .into(db.vocabularyEntries)
          .insert(
            VocabularyEntriesCompanion.insert(
              id: 'vocab-1',
              bookId: 'book-1',
              word: 'serendipity',
              createdAt: now,
              updatedAt: now,
            ),
          );

      final entries = await db.select(db.vocabularyEntries).get();

      expect(entries, hasLength(1));
      expect(entries.first.id, 'vocab-1');
      expect(entries.first.bookId, 'book-1');
      expect(entries.first.word, 'serendipity');
      expect(entries.first.createdAt, now);
      expect(entries.first.updatedAt, now);
    });

    test('默认值应正确', () async {
      final now = _sec(2024, 6, 15, 10, 30, 0);
      await db
          .into(db.vocabularyEntries)
          .insert(
            VocabularyEntriesCompanion.insert(
              id: 'vocab-defaults',
              bookId: 'book-1',
              word: 'ephemeral',
              createdAt: now,
              updatedAt: now,
            ),
          );

      final entry = (await db.select(db.vocabularyEntries).get()).first;

      expect(entry.masteryLevel, 'new');
      expect(entry.reviewCount, 0);
      expect(entry.needsSync, true);
    });

    test('nullable 字段可以为 null', () async {
      final now = _sec(2024, 6, 15, 10, 30, 0);
      await db
          .into(db.vocabularyEntries)
          .insert(
            VocabularyEntriesCompanion.insert(
              id: 'vocab-nullable',
              bookId: 'book-1',
              word: 'ubiquitous',
              createdAt: now,
              updatedAt: now,
            ),
          );

      final entry = (await db.select(db.vocabularyEntries).get()).first;

      expect(entry.contextSentence, isNull);
      expect(entry.chapterIndex, isNull);
      expect(entry.position, isNull);
      expect(entry.definition, isNull);
      expect(entry.phonetic, isNull);
      expect(entry.partOfSpeech, isNull);
      expect(entry.nextReviewAt, isNull);
      expect(entry.deletedAt, isNull);
    });

    test('nullable 字段可以设置非 null 值', () async {
      final now = _sec(2024, 6, 15, 10, 30, 0);
      final nextReview = _sec(2024, 6, 18, 10, 30, 0);

      await db
          .into(db.vocabularyEntries)
          .insert(
            VocabularyEntriesCompanion.insert(
              id: 'vocab-full',
              bookId: 'book-1',
              word: 'paradigm',
              contextSentence: const Value(
                'This represents a paradigm shift in thinking.',
              ),
              chapterIndex: const Value(5),
              position: const Value(0.67),
              definition: const Value('范式；典范'),
              phonetic: const Value('/paerədaɪm/'),
              partOfSpeech: const Value('noun'),
              masteryLevel: const Value('learning'),
              reviewCount: const Value(3),
              nextReviewAt: Value(nextReview),
              createdAt: now,
              updatedAt: now,
            ),
          );

      final entry = (await db.select(db.vocabularyEntries).get()).first;

      expect(entry.word, 'paradigm');
      expect(
        entry.contextSentence,
        'This represents a paradigm shift in thinking.',
      );
      expect(entry.chapterIndex, 5);
      expect(entry.position, closeTo(0.67, 1e-9));
      expect(entry.definition, '范式；典范');
      expect(entry.phonetic, '/paerədaɪm/');
      expect(entry.partOfSpeech, 'noun');
      expect(entry.masteryLevel, 'learning');
      expect(entry.reviewCount, 3);
      expect(entry.nextReviewAt, nextReview);
    });

    test('masteryLevel 默认值应为 new', () async {
      final now = _sec(2024, 6, 15, 10, 30, 0);
      await db
          .into(db.vocabularyEntries)
          .insert(
            VocabularyEntriesCompanion.insert(
              id: 'vocab-mastery',
              bookId: 'book-1',
              word: 'resilience',
              createdAt: now,
              updatedAt: now,
            ),
          );

      final entry = (await db.select(db.vocabularyEntries).get()).first;
      expect(entry.masteryLevel, 'new');
    });

    test('可以更新 masteryLevel 为其他状态', () async {
      final now = _sec(2024, 6, 15, 10, 30, 0);
      await db
          .into(db.vocabularyEntries)
          .insert(
            VocabularyEntriesCompanion.insert(
              id: 'vocab-update',
              bookId: 'book-1',
              word: 'eloquent',
              createdAt: now,
              updatedAt: now,
            ),
          );

      await (db.update(
        db.vocabularyEntries,
      )..where((v) => v.id.equals('vocab-update'))).write(
        const VocabularyEntriesCompanion(
          masteryLevel: Value('mastered'),
          reviewCount: Value(10),
        ),
      );

      final entry = (await db.select(db.vocabularyEntries).get()).first;
      expect(entry.masteryLevel, 'mastered');
      expect(entry.reviewCount, 10);
    });
  });
}
