/// BookChapters 表定义测试
///
/// 使用 NativeDatabase.memory() 内存数据库验证章节表的基本 CRUD 操作、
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

  group('BookChapters 表', () {
    test('插入章节后应能读取回来', () async {
      final now = _sec(2024, 6, 15, 10, 30, 0);
      await db
          .into(db.bookChapters)
          .insert(
            BookChaptersCompanion.insert(
              id: 'chapter-1',
              bookId: 'book-1',
              chapterIndex: 0,
              title: '第一章 开篇',
              createdAt: now,
              updatedAt: now,
            ),
          );

      final chapters = await db.select(db.bookChapters).get();

      expect(chapters, hasLength(1));
      expect(chapters.first.id, 'chapter-1');
      expect(chapters.first.bookId, 'book-1');
      expect(chapters.first.chapterIndex, 0);
      expect(chapters.first.title, '第一章 开篇');
      expect(chapters.first.createdAt, now);
      expect(chapters.first.updatedAt, now);
    });

    test('默认值应正确', () async {
      final now = _sec(2024, 6, 15, 10, 30, 0);
      await db
          .into(db.bookChapters)
          .insert(
            BookChaptersCompanion.insert(
              id: 'chapter-defaults',
              bookId: 'book-1',
              chapterIndex: 0,
              title: '测试默认值',
              createdAt: now,
              updatedAt: now,
            ),
          );

      final chapter = (await db.select(db.bookChapters).get()).first;

      expect(chapter.depth, 0);
      expect(chapter.wordCount, 0);
      expect(chapter.needsSync, true);
    });

    test('nullable 字段可以为 null', () async {
      final now = _sec(2024, 6, 15, 10, 30, 0);
      await db
          .into(db.bookChapters)
          .insert(
            BookChaptersCompanion.insert(
              id: 'chapter-nullable',
              bookId: 'book-1',
              chapterIndex: 0,
              title: '测试 nullable',
              createdAt: now,
              updatedAt: now,
            ),
          );

      final chapter = (await db.select(db.bookChapters).get()).first;

      expect(chapter.parentId, isNull);
      expect(chapter.contentRef, isNull);
    });

    test('nullable 字段可以设置非 null 值', () async {
      final now = _sec(2024, 6, 15, 10, 30, 0);
      await db
          .into(db.bookChapters)
          .insert(
            BookChaptersCompanion.insert(
              id: 'chapter-full',
              bookId: 'book-1',
              chapterIndex: 1,
              title: '第一节',
              parentId: const Value('chapter-parent'),
              depth: const Value(1),
              wordCount: const Value(3500),
              contentRef: const Value('OEBPS/chapter01.xhtml'),
              createdAt: now,
              updatedAt: now,
            ),
          );

      final chapter = (await db.select(db.bookChapters).get()).first;

      expect(chapter.parentId, 'chapter-parent');
      expect(chapter.depth, 1);
      expect(chapter.wordCount, 3500);
      expect(chapter.contentRef, 'OEBPS/chapter01.xhtml');
    });

    test('主键冲突应抛出异常', () async {
      final now = _sec(2024, 6, 15, 10, 30, 0);
      final companion = BookChaptersCompanion.insert(
        id: 'same-id',
        bookId: 'book-1',
        chapterIndex: 0,
        title: '章节',
        createdAt: now,
        updatedAt: now,
      );

      await db.into(db.bookChapters).insert(companion);

      expect(
        () => db.into(db.bookChapters).insert(companion),
        throwsA(isA<SqliteException>()),
      );
    });
  });
}
