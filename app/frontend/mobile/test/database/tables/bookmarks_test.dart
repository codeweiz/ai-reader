/// Bookmarks 表定义测试
///
/// 使用 NativeDatabase.memory() 内存数据库验证书签表的基本 CRUD 操作、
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

  group('Bookmarks 表', () {
    test('插入书签后应能读取回来', () async {
      final now = _sec(2024, 6, 15, 10, 30, 0);
      await db
          .into(db.bookmarks)
          .insert(
            BookmarksCompanion.insert(
              id: 'bookmark-1',
              bookId: 'book-1',
              position: 0.42,
              createdAt: now,
              updatedAt: now,
            ),
          );

      final bookmarks = await db.select(db.bookmarks).get();

      expect(bookmarks, hasLength(1));
      expect(bookmarks.first.id, 'bookmark-1');
      expect(bookmarks.first.bookId, 'book-1');
      expect(bookmarks.first.position, 0.42);
      expect(bookmarks.first.createdAt, now);
      expect(bookmarks.first.updatedAt, now);
    });

    test('默认值应正确', () async {
      final now = _sec(2024, 6, 15, 10, 30, 0);
      await db
          .into(db.bookmarks)
          .insert(
            BookmarksCompanion.insert(
              id: 'bookmark-defaults',
              bookId: 'book-1',
              position: 0.0,
              createdAt: now,
              updatedAt: now,
            ),
          );

      final bookmark = (await db.select(db.bookmarks).get()).first;

      expect(bookmark.needsSync, true);
    });

    test('nullable 字段可以为 null', () async {
      final now = _sec(2024, 6, 15, 10, 30, 0);
      await db
          .into(db.bookmarks)
          .insert(
            BookmarksCompanion.insert(
              id: 'bookmark-nullable',
              bookId: 'book-1',
              position: 0.5,
              createdAt: now,
              updatedAt: now,
            ),
          );

      final bookmark = (await db.select(db.bookmarks).get()).first;

      expect(bookmark.chapterIndex, isNull);
      expect(bookmark.title, isNull);
      expect(bookmark.color, isNull);
      expect(bookmark.deletedAt, isNull);
    });

    test('nullable 字段可以设置非 null 值', () async {
      final now = _sec(2024, 6, 15, 10, 30, 0);
      final deletedTime = _sec(2024, 6, 16, 10, 30, 0);
      await db
          .into(db.bookmarks)
          .insert(
            BookmarksCompanion.insert(
              id: 'bookmark-full',
              bookId: 'book-1',
              chapterIndex: const Value(3),
              position: 0.75,
              title: const Value('重要段落'),
              color: const Value('#FF5722'),
              deletedAt: Value(deletedTime),
              createdAt: now,
              updatedAt: now,
            ),
          );

      final bookmark = (await db.select(db.bookmarks).get()).first;

      expect(bookmark.chapterIndex, 3);
      expect(bookmark.title, '重要段落');
      expect(bookmark.color, '#FF5722');
      expect(bookmark.deletedAt, deletedTime);
    });

    test('position 字段应存储浮点数精度', () async {
      final now = _sec(2024, 6, 15, 10, 30, 0);
      await db
          .into(db.bookmarks)
          .insert(
            BookmarksCompanion.insert(
              id: 'bookmark-precision',
              bookId: 'book-1',
              position: 0.123456789,
              createdAt: now,
              updatedAt: now,
            ),
          );

      final bookmark = (await db.select(db.bookmarks).get()).first;

      expect(bookmark.position, closeTo(0.123456789, 1e-9));
    });
  });
}
