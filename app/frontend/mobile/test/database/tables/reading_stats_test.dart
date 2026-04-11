/// ReadingStatsEntries 表定义测试
///
/// 使用 NativeDatabase.memory() 内存数据库验证阅读统计表的基本 CRUD 操作、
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

  group('ReadingStatsEntries 表', () {
    test('插入统计记录后应能读取回来', () async {
      final now = _sec(2024, 6, 15, 10, 30, 0);
      await db
          .into(db.readingStatsEntries)
          .insert(
            ReadingStatsEntriesCompanion.insert(
              id: 'stats-1',
              bookId: 'book-1',
              createdAt: now,
              updatedAt: now,
            ),
          );

      final stats = await db.select(db.readingStatsEntries).get();

      expect(stats, hasLength(1));
      expect(stats.first.id, 'stats-1');
      expect(stats.first.bookId, 'book-1');
      expect(stats.first.createdAt, now);
      expect(stats.first.updatedAt, now);
    });

    test('默认值应正确', () async {
      final now = _sec(2024, 6, 15, 10, 30, 0);
      await db
          .into(db.readingStatsEntries)
          .insert(
            ReadingStatsEntriesCompanion.insert(
              id: 'stats-defaults',
              bookId: 'book-1',
              createdAt: now,
              updatedAt: now,
            ),
          );

      final entry = (await db.select(db.readingStatsEntries).get()).first;

      expect(entry.sessionsCount, 0);
      expect(entry.averageSpeed, 0);
      expect(entry.completionRate, 0.0);
      expect(entry.needsSync, true);
    });

    test('nullable 字段可以为 null', () async {
      final now = _sec(2024, 6, 15, 10, 30, 0);
      await db
          .into(db.readingStatsEntries)
          .insert(
            ReadingStatsEntriesCompanion.insert(
              id: 'stats-nullable',
              bookId: 'book-1',
              createdAt: now,
              updatedAt: now,
            ),
          );

      final entry = (await db.select(db.readingStatsEntries).get()).first;

      expect(entry.startedAt, isNull);
      expect(entry.completedAt, isNull);
      expect(entry.deletedAt, isNull);
    });

    test('nullable 字段可以设置非 null 值', () async {
      final now = _sec(2024, 6, 15, 10, 30, 0);
      final startTime = _sec(2024, 1, 15);
      final completeTime = _sec(2024, 3, 20);
      final deleteTime = _sec(2024, 4, 1);

      await db
          .into(db.readingStatsEntries)
          .insert(
            ReadingStatsEntriesCompanion.insert(
              id: 'stats-full',
              bookId: 'book-1',
              sessionsCount: const Value(42),
              averageSpeed: const Value(320),
              completionRate: const Value(0.95),
              startedAt: Value(startTime),
              completedAt: Value(completeTime),
              deletedAt: Value(deleteTime),
              createdAt: now,
              updatedAt: now,
            ),
          );

      final entry = (await db.select(db.readingStatsEntries).get()).first;

      expect(entry.sessionsCount, 42);
      expect(entry.averageSpeed, 320);
      expect(entry.completionRate, closeTo(0.95, 1e-9));
      expect(entry.startedAt, startTime);
      expect(entry.completedAt, completeTime);
      expect(entry.deletedAt, deleteTime);
    });

    test('completionRate 应支持 0.0 到 1.0 范围', () async {
      final now = _sec(2024, 6, 15, 10, 30, 0);

      await db
          .into(db.readingStatsEntries)
          .insert(
            ReadingStatsEntriesCompanion.insert(
              id: 'stats-zero',
              bookId: 'book-1',
              completionRate: const Value(0.0),
              createdAt: now,
              updatedAt: now,
            ),
          );

      await db
          .into(db.readingStatsEntries)
          .insert(
            ReadingStatsEntriesCompanion.insert(
              id: 'stats-full-complete',
              bookId: 'book-2',
              completionRate: const Value(1.0),
              createdAt: now,
              updatedAt: now,
            ),
          );

      final entries = await db.select(db.readingStatsEntries).get();

      final zeroEntry = entries.firstWhere((e) => e.id == 'stats-zero');
      final fullEntry = entries.firstWhere(
        (e) => e.id == 'stats-full-complete',
      );

      expect(zeroEntry.completionRate, 0.0);
      expect(fullEntry.completionRate, 1.0);
    });
  });
}
