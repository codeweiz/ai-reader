/// SyncMixin 单元测试
///
/// 通过 BookDao 测试 SyncMixin 提供的同步标记操作。
/// 使用内存数据库，每个测试用例独立隔离。
import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:flutter_test/flutter_test.dart';

import 'package:ai_reader/database/database.dart';
import 'package:ai_reader/database/daos/book_dao.dart';

import 'test_helpers.dart';

void main() {
  late AppDatabase db;
  late BookDao dao;

  setUp(() {
    db = createTestDatabase();
    dao = BookDao(db);
  });

  tearDown(() async {
    await db.close();
  });

  group('SyncMixin', () {
    group('getUnsynced', () {
      test('应只返回 needsSync=true 的行', () async {
        // 默认 needsSync=true
        await dao.upsert(testBook(id: 'unsynced', needsSync: true));
        await dao.upsert(testBook(id: 'synced', needsSync: false));

        final unsynced = await dao.getUnsynced();

        expect(unsynced, hasLength(1));
        expect(unsynced.first.id, 'unsynced');
      });

      test('空表应返回空列表', () async {
        final unsynced = await dao.getUnsynced();
        expect(unsynced, isEmpty);
      });

      test('所有行都已同步时应返回空列表', () async {
        await dao.upsert(testBook(id: 'synced-1', needsSync: false));
        await dao.upsert(testBook(id: 'synced-2', needsSync: false));

        final unsynced = await dao.getUnsynced();
        expect(unsynced, isEmpty);
      });

      test('带 limit 参数应限制返回数量', () async {
        await dao.upsert(testBook(id: 'need-1', needsSync: true));
        await dao.upsert(testBook(id: 'need-2', needsSync: true));
        await dao.upsert(testBook(id: 'need-3', needsSync: true));

        final unsynced = await dao.getUnsynced(limit: 2);

        expect(unsynced, hasLength(2));
      });

      test('limit 大于实际行数时应返回全部', () async {
        await dao.upsert(testBook(id: 'only-one', needsSync: true));

        final unsynced = await dao.getUnsynced(limit: 100);
        expect(unsynced, hasLength(1));
      });
    });

    group('markSynced', () {
      test('应将 needsSync 设为 false', () async {
        await dao.upsert(testBook(id: 'mark-me', needsSync: true));

        final count = await dao.markSynced('mark-me');
        expect(count, 1);

        final result = await dao.getById('mark-me');
        expect(result!.needsSync, isFalse);
      });

      test('标记后不应出现在 getUnsynced 结果中', () async {
        await dao.upsert(testBook(id: 'sync-done', needsSync: true));

        await dao.markSynced('sync-done');

        final unsynced = await dao.getUnsynced();
        expect(unsynced, isEmpty);
      });

      test('不存在的 ID 应返回 0', () async {
        final count = await dao.markSynced('nonexistent');
        expect(count, 0);
      });
    });

    group('markAllSynced', () {
      test('应批量将 needsSync 设为 false', () async {
        await dao.upsert(testBook(id: 'batch-1', needsSync: true));
        await dao.upsert(testBook(id: 'batch-2', needsSync: true));
        await dao.upsert(testBook(id: 'batch-3', needsSync: true));

        await dao.markAllSynced(['batch-1', 'batch-2', 'batch-3']);

        final unsynced = await dao.getUnsynced();
        expect(unsynced, isEmpty);

        // 逐个验证
        for (final id in ['batch-1', 'batch-2', 'batch-3']) {
          final entry = await dao.getById(id);
          expect(entry!.needsSync, isFalse);
        }
      });

      test('部分 ID 不存在时不应报错', () async {
        await dao.upsert(testBook(id: 'exists', needsSync: true));

        // 包含一个不存在的 ID
        await dao.markAllSynced(['exists', 'ghost']);

        final entry = await dao.getById('exists');
        expect(entry!.needsSync, isFalse);
      });

      test('空 ID 列表不应报错', () async {
        await dao.markAllSynced([]);
        // 不抛异常即为通过
      });

      test('只标记指定的 ID，不影响其他行', () async {
        await dao.upsert(testBook(id: 'target', needsSync: true));
        await dao.upsert(testBook(id: 'bystander', needsSync: true));

        await dao.markAllSynced(['target']);

        final target = await dao.getById('target');
        expect(target!.needsSync, isFalse);

        final bystander = await dao.getById('bystander');
        expect(bystander!.needsSync, isTrue);
      });
    });
  });
}
