/// CreationDao 单元测试
///
/// 使用 NativeDatabase.memory() 内存数据库测试所有 DAO 方法。
import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:flutter_test/flutter_test.dart';

import 'package:ai_reader/database/database.dart';
import 'package:ai_reader/database/daos/creation_dao.dart';

import '../engine/test_helpers.dart';

void main() {
  late AppDatabase db;
  late CreationDao dao;

  setUp(() {
    db = createTestDatabase();
    dao = CreationDao(db);
  });

  tearDown(() async {
    await db.close();
  });

  group('CreationDao', () {
    test('插入创作后应能查询到', () async {
      await dao.upsert(testCreation());

      final all = await dao.getAllActive();

      expect(all, hasLength(1));
      expect(all.first.title, '测试创作');
      expect(all.first.status, 'draft');
    });

    test('按状态筛选应返回匹配创作', () async {
      await dao.upsert(testCreation(id: 'c-1', title: '草稿一', status: 'draft'));
      await dao.upsert(
        testCreation(id: 'c-2', title: '编辑中', status: 'editing'),
      );
      await dao.upsert(testCreation(id: 'c-3', title: '草稿二', status: 'draft'));

      final drafts = await dao.getCreationsByStatus('draft');

      expect(drafts, hasLength(2));
      expect(drafts.every((c) => c.status == 'draft'), isTrue);
    });

    test('getCreationsByStatus 应按更新时间倒序排列', () async {
      final earlier = DateTime(2024, 1, 1);
      final later = DateTime(2024, 6, 1);

      await dao.upsert(
        testCreation(
          id: 'c-old',
          status: 'draft',
          updatedAt: earlier,
          createdAt: earlier,
        ),
      );
      await dao.upsert(
        testCreation(
          id: 'c-new',
          status: 'draft',
          updatedAt: later,
          createdAt: later,
        ),
      );

      final drafts = await dao.getCreationsByStatus('draft');

      expect(drafts.first.id, 'c-new');
      expect(drafts.last.id, 'c-old');
    });

    test('watchAllCreations 应在数据变化时发出新事件', () async {
      final stream = dao.watchAllCreations();

      expect(await stream.first, isEmpty);

      await dao.upsert(testCreation());
      final after = await stream.first;
      expect(after, hasLength(1));
    });

    test('软删除后应从 getCreationsByStatus 消失', () async {
      await dao.upsert(testCreation(id: 'c-del', status: 'draft'));

      await dao.softDelete('c-del');

      final drafts = await dao.getCreationsByStatus('draft');
      expect(drafts, isEmpty);
    });

    test('getUnsynced 应返回需要同步的创作', () async {
      await dao.upsert(testCreation(id: 'c-sync', needsSync: true));
      await dao.upsert(testCreation(id: 'c-done', needsSync: false));

      final unsynced = await dao.getUnsynced();

      expect(unsynced, hasLength(1));
      expect(unsynced.first.id, 'c-sync');
    });
  });
}
