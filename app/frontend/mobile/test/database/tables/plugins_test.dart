/// Plugins 表定义测试
///
/// 使用 NativeDatabase.memory() 内存数据库验证插件表的基本 CRUD 操作、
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

  group('Plugins 表', () {
    test('插入插件后应能读取回来', () async {
      final now = _sec(2024, 6, 15, 10, 30, 0);
      await db
          .into(db.plugins)
          .insert(
            PluginsCompanion.insert(
              id: 'plugin-1',
              name: '笔趣阁书源',
              version: '1.0.0',
              installedAt: now,
              createdAt: now,
              updatedAt: now,
            ),
          );

      final plugins = await db.select(db.plugins).get();

      expect(plugins, hasLength(1));
      expect(plugins.first.id, 'plugin-1');
      expect(plugins.first.name, '笔趣阁书源');
      expect(plugins.first.version, '1.0.0');
      expect(plugins.first.installedAt, now);
      expect(plugins.first.createdAt, now);
      expect(plugins.first.updatedAt, now);
    });

    test('默认值应正确', () async {
      final now = _sec(2024, 6, 15, 10, 30, 0);
      await db
          .into(db.plugins)
          .insert(
            PluginsCompanion.insert(
              id: 'plugin-defaults',
              name: '测试插件',
              version: '0.1.0',
              installedAt: now,
              createdAt: now,
              updatedAt: now,
            ),
          );

      final plugin = (await db.select(db.plugins).get()).first;

      expect(plugin.isEnabled, true);
      expect(plugin.needsSync, true);
    });

    test('nullable 字段可以为 null', () async {
      final now = _sec(2024, 6, 15, 10, 30, 0);
      await db
          .into(db.plugins)
          .insert(
            PluginsCompanion.insert(
              id: 'plugin-nullable',
              name: '最小插件',
              version: '1.0.0',
              installedAt: now,
              createdAt: now,
              updatedAt: now,
            ),
          );

      final plugin = (await db.select(db.plugins).get()).first;

      expect(plugin.description, isNull);
      expect(plugin.author, isNull);
      expect(plugin.sourceUrl, isNull);
      expect(plugin.config, isNull);
      expect(plugin.deletedAt, isNull);
    });

    test('nullable 字段可以设置非 null 值', () async {
      final now = _sec(2024, 6, 15, 10, 30, 0);
      final deleteTime = _sec(2024, 7, 15, 10, 30, 0);

      await db
          .into(db.plugins)
          .insert(
            PluginsCompanion.insert(
              id: 'plugin-full',
              name: '全功能书源',
              version: '2.1.0',
              description: const Value('支持多个小说站点的书源插件'),
              author: const Value('AI-Reader 社区'),
              sourceUrl: const Value('https://example.com/plugin'),
              config: const Value('{"timeout": 5000, "retries": 3}'),
              isEnabled: const Value(false),
              installedAt: now,
              deletedAt: Value(deleteTime),
              createdAt: now,
              updatedAt: now,
            ),
          );

      final plugin = (await db.select(db.plugins).get()).first;

      expect(plugin.description, '支持多个小说站点的书源插件');
      expect(plugin.author, 'AI-Reader 社区');
      expect(plugin.sourceUrl, 'https://example.com/plugin');
      expect(plugin.config, '{"timeout": 5000, "retries": 3}');
      expect(plugin.isEnabled, false);
      expect(plugin.deletedAt, deleteTime);
    });

    test('isEnabled 默认为 true', () async {
      final now = _sec(2024, 6, 15, 10, 30, 0);
      await db
          .into(db.plugins)
          .insert(
            PluginsCompanion.insert(
              id: 'plugin-enabled',
              name: '默认启用插件',
              version: '1.0.0',
              installedAt: now,
              createdAt: now,
              updatedAt: now,
            ),
          );

      final plugin = (await db.select(db.plugins).get()).first;
      expect(plugin.isEnabled, true);
    });

    test('可以禁用插件', () async {
      final now = _sec(2024, 6, 15, 10, 30, 0);
      await db
          .into(db.plugins)
          .insert(
            PluginsCompanion.insert(
              id: 'plugin-disable',
              name: '待禁用插件',
              version: '1.0.0',
              installedAt: now,
              createdAt: now,
              updatedAt: now,
            ),
          );

      await (db.update(db.plugins)..where((p) => p.id.equals('plugin-disable')))
          .write(const PluginsCompanion(isEnabled: Value(false)));

      final plugin = (await db.select(db.plugins).get()).first;
      expect(plugin.isEnabled, false);
    });
  });
}
