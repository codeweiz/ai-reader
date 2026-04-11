/// PluginDao 单元测试
///
/// 使用 NativeDatabase.memory() 内存数据库测试所有 DAO 方法。
import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:flutter_test/flutter_test.dart';

import 'package:ai_reader/database/database.dart';
import 'package:ai_reader/database/daos/plugin_dao.dart';

import '../engine/test_helpers.dart';

void main() {
  late AppDatabase db;
  late PluginDao dao;

  setUp(() {
    db = createTestDatabase();
    dao = PluginDao(db);
  });

  tearDown(() async {
    await db.close();
  });

  group('PluginDao', () {
    test('插入插件后应能查询到', () async {
      await dao.upsert(testPlugin());

      final all = await dao.getAllActive();

      expect(all, hasLength(1));
      expect(all.first.name, '测试插件');
      expect(all.first.version, '1.0.0');
      expect(all.first.isEnabled, isTrue);
    });

    test('getEnabledPlugins 应只返回已启用的插件', () async {
      await dao.upsert(testPlugin(id: 'p-on', name: '启用插件', isEnabled: true));
      await dao.upsert(testPlugin(id: 'p-off', name: '禁用插件', isEnabled: false));

      final enabled = await dao.getEnabledPlugins();

      expect(enabled, hasLength(1));
      expect(enabled.first.name, '启用插件');
    });

    test('watchEnabledPlugins 应在数据变化时发出新事件', () async {
      final stream = dao.watchEnabledPlugins();

      expect(await stream.first, isEmpty);

      await dao.upsert(testPlugin(id: 'p-w', isEnabled: true));
      final after = await stream.first;
      expect(after, hasLength(1));
    });

    test('软删除后应从 getEnabledPlugins 消失', () async {
      await dao.upsert(testPlugin(id: 'p-del', isEnabled: true));

      await dao.softDelete('p-del');

      final enabled = await dao.getEnabledPlugins();
      expect(enabled, isEmpty);
    });

    test('getUnsynced 应返回需要同步的插件', () async {
      await dao.upsert(testPlugin(id: 'p-sync', needsSync: true));
      await dao.upsert(testPlugin(id: 'p-done', needsSync: false));

      final unsynced = await dao.getUnsynced();

      expect(unsynced, hasLength(1));
      expect(unsynced.first.id, 'p-sync');
    });
  });
}
