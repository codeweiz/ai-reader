/// ReadingStatsDao 单元测试
///
/// 使用 NativeDatabase.memory() 内存数据库测试所有 DAO 方法。
import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:flutter_test/flutter_test.dart';

import 'package:ai_reader/database/database.dart';
import 'package:ai_reader/database/daos/reading_stats_dao.dart';

import '../engine/test_helpers.dart';

void main() {
  late AppDatabase db;
  late ReadingStatsDao dao;

  setUp(() {
    db = createTestDatabase();
    dao = ReadingStatsDao(db);
  });

  tearDown(() async {
    await db.close();
  });

  group('ReadingStatsDao', () {
    test('插入统计后应能按书籍 ID 查询到', () async {
      await dao.upsertStats(testReadingStats());

      final stats = await dao.getStatsByBookId('test-book-1');

      expect(stats, isNotNull);
      expect(stats!.bookId, 'test-book-1');
      expect(stats.sessionsCount, 0);
      expect(stats.completionRate, 0.0);
    });

    test('查询不存在的书籍应返回 null', () async {
      final stats = await dao.getStatsByBookId('nonexistent');
      expect(stats, isNull);
    });

    test('upsertStats 冲突时应更新已有记录', () async {
      await dao.upsertStats(testReadingStats(id: 's-1', sessionsCount: 1));

      await dao.upsertStats(testReadingStats(id: 's-1', sessionsCount: 5));

      final result = await dao.getStatsByBookId('test-book-1');
      expect(result!.sessionsCount, 5);
    });

    test('软删除后应从 getStatsByBookId 消失', () async {
      await dao.upsertStats(testReadingStats(id: 's-del'));

      await dao.softDelete('s-del');

      final result = await dao.getStatsByBookId('test-book-1');
      expect(result, isNull);
    });

    test('watchStatsByBookId 应在数据变化时发出新事件', () async {
      final stream = dao.watchStatsByBookId('test-book-1');

      expect(await stream.first, isNull);

      await dao.upsertStats(testReadingStats());
      final after = await stream.first;
      expect(after, isNotNull);
      expect(after!.sessionsCount, 0);
    });

    test('getUnsynced 应返回需要同步的记录', () async {
      await dao.upsertStats(testReadingStats(id: 's-sync', needsSync: true));
      await dao.upsertStats(
        testReadingStats(id: 's-done', bookId: 'book-2', needsSync: false),
      );

      final unsynced = await dao.getUnsynced();

      expect(unsynced, hasLength(1));
      expect(unsynced.first.id, 's-sync');
    });
  });
}
