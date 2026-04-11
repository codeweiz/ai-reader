/// Creations 表定义测试
///
/// 使用 NativeDatabase.memory() 内存数据库验证创作表的基本 CRUD 操作、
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

  group('Creations 表', () {
    test('插入创作后应能读取回来', () async {
      final now = _sec(2024, 6, 15, 10, 30, 0);
      await db
          .into(db.creations)
          .insert(
            CreationsCompanion.insert(
              id: 'creation-1',
              title: '读《百年孤独》有感',
              createdAt: now,
              updatedAt: now,
            ),
          );

      final creations = await db.select(db.creations).get();

      expect(creations, hasLength(1));
      expect(creations.first.id, 'creation-1');
      expect(creations.first.title, '读《百年孤独》有感');
      expect(creations.first.createdAt, now);
      expect(creations.first.updatedAt, now);
    });

    test('默认值应正确', () async {
      final now = _sec(2024, 6, 15, 10, 30, 0);
      await db
          .into(db.creations)
          .insert(
            CreationsCompanion.insert(
              id: 'creation-defaults',
              title: '测试默认值',
              createdAt: now,
              updatedAt: now,
            ),
          );

      final creation = (await db.select(db.creations).get()).first;

      expect(creation.status, 'draft');
      expect(creation.wordCount, 0);
      expect(creation.needsSync, true);
    });

    test('nullable 字段可以为 null', () async {
      final now = _sec(2024, 6, 15, 10, 30, 0);
      await db
          .into(db.creations)
          .insert(
            CreationsCompanion.insert(
              id: 'creation-nullable',
              title: '测试 nullable',
              createdAt: now,
              updatedAt: now,
            ),
          );

      final creation = (await db.select(db.creations).get()).first;

      expect(creation.content, isNull);
      expect(creation.platform, isNull);
      expect(creation.deletedAt, isNull);
    });

    test('nullable 字段可以设置非 null 值', () async {
      final now = _sec(2024, 6, 15, 10, 30, 0);
      final deleteTime = _sec(2024, 6, 22, 10, 30, 0);

      await db
          .into(db.creations)
          .insert(
            CreationsCompanion.insert(
              id: 'creation-full',
              title: '知识管理的艺术',
              content: const Value('在信息爆炸的时代，如何有效管理知识成为每个人必须面对的课题...'),
              status: const Value('editing'),
              platform: const Value('公众号'),
              wordCount: const Value(2500),
              deletedAt: Value(deleteTime),
              createdAt: now,
              updatedAt: now,
            ),
          );

      final creation = (await db.select(db.creations).get()).first;

      expect(creation.title, '知识管理的艺术');
      expect(creation.content, startsWith('在信息爆炸'));
      expect(creation.status, 'editing');
      expect(creation.platform, '公众号');
      expect(creation.wordCount, 2500);
      expect(creation.deletedAt, deleteTime);
    });

    test('status 默认值应为 draft', () async {
      final now = _sec(2024, 6, 15, 10, 30, 0);
      await db
          .into(db.creations)
          .insert(
            CreationsCompanion.insert(
              id: 'creation-status',
              title: '新草稿',
              createdAt: now,
              updatedAt: now,
            ),
          );

      final creation = (await db.select(db.creations).get()).first;
      expect(creation.status, 'draft');
    });

    test('可以更新 status 为 published', () async {
      final now = _sec(2024, 6, 15, 10, 30, 0);
      await db
          .into(db.creations)
          .insert(
            CreationsCompanion.insert(
              id: 'creation-publish',
              title: '即将发布的文章',
              createdAt: now,
              updatedAt: now,
            ),
          );

      await (db.update(
        db.creations,
      )..where((c) => c.id.equals('creation-publish'))).write(
        const CreationsCompanion(
          status: Value('published'),
          wordCount: Value(1800),
        ),
      );

      final creation = (await db.select(db.creations).get()).first;
      expect(creation.status, 'published');
      expect(creation.wordCount, 1800);
    });
  });
}
