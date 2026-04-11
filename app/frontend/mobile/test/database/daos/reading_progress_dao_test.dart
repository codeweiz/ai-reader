/// ReadingProgressDao 单元测试
///
/// 使用 NativeDatabase.memory() 内存数据库测试所有 DAO 方法。
import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:flutter_test/flutter_test.dart';

import 'package:ai_reader/database/database.dart';
import 'package:ai_reader/database/daos/reading_progress_dao.dart';

import '../engine/test_helpers.dart';

void main() {
  late AppDatabase db;
  late ReadingProgressDao dao;

  setUp(() {
    db = createTestDatabase();
    dao = ReadingProgressDao(db);
  });

  tearDown(() async {
    await db.close();
  });

  group('ReadingProgressDao', () {
    test('插入进度后应能按书籍 ID 查询到', () async {
      await dao.upsertProgress(testReadingProgress());

      final progress = await dao.getProgressByBookId('test-book-1');

      expect(progress, isNotNull);
      expect(progress!.bookId, 'test-book-1');
      expect(progress.currentChapter, 0);
      expect(progress.currentPosition, 0.0);
    });

    test('查询不存在的书籍应返回 null', () async {
      final progress = await dao.getProgressByBookId('nonexistent');
      expect(progress, isNull);
    });

    test('getAllActiveProgress 应按 lastReadAt 倒序排列', () async {
      final earlier = DateTime(2024, 1, 1);
      final later = DateTime(2024, 6, 1);

      await dao.upsertProgress(
        testReadingProgress(
          id: 'p-old',
          bookId: 'book-1',
          lastReadAt: earlier,
          createdAt: earlier,
          updatedAt: earlier,
        ),
      );
      await dao.upsertProgress(
        testReadingProgress(
          id: 'p-new',
          bookId: 'book-2',
          lastReadAt: later,
          createdAt: later,
          updatedAt: later,
        ),
      );

      final all = await dao.getAllActiveProgress();

      expect(all, hasLength(2));
      expect(all.first.id, 'p-new');
      expect(all.last.id, 'p-old');
    });

    test('updatePosition 应更新章节和位置', () async {
      await dao.upsertProgress(
        testReadingProgress(id: 'p-1', bookId: 'book-1'),
      );

      await dao.updatePosition('book-1', 3, 0.75);

      final updated = await dao.getProgressByBookId('book-1');
      expect(updated, isNotNull);
      expect(updated!.currentChapter, 3);
      expect(updated.currentPosition, 0.75);
      expect(updated.needsSync, isTrue);
    });

    test('addReadingTime 应累加阅读时长', () async {
      await dao.upsertProgress(
        testReadingProgress(
          id: 'p-1',
          bookId: 'book-1',
          totalReadingSeconds: 100,
        ),
      );

      await dao.addReadingTime('book-1', 50);

      final updated = await dao.getProgressByBookId('book-1');
      expect(updated, isNotNull);
      expect(updated!.totalReadingSeconds, 150);
      expect(updated.needsSync, isTrue);
    });

    test('addReadingTime 多次累加应正确计算', () async {
      await dao.upsertProgress(
        testReadingProgress(
          id: 'p-1',
          bookId: 'book-1',
          totalReadingSeconds: 0,
        ),
      );

      await dao.addReadingTime('book-1', 30);
      await dao.addReadingTime('book-1', 20);
      await dao.addReadingTime('book-1', 10);

      final updated = await dao.getProgressByBookId('book-1');
      expect(updated!.totalReadingSeconds, 60);
    });

    test('软删除后应从 getAllActiveProgress 消失', () async {
      await dao.upsertProgress(
        testReadingProgress(id: 'p-del', bookId: 'book-del'),
      );

      await dao.softDelete('p-del');

      final all = await dao.getAllActiveProgress();
      expect(all.any((p) => p.id == 'p-del'), isFalse);
    });

    test('watchProgressByBookId 应在数据变化时发出新事件', () async {
      final stream = dao.watchProgressByBookId('book-1');

      expect(await stream.first, isNull);

      await dao.upsertProgress(
        testReadingProgress(id: 'p-1', bookId: 'book-1'),
      );
      final after = await stream.first;
      expect(after, isNotNull);
      expect(after!.bookId, 'book-1');
    });

    test('upsertProgress 冲突时应更新已有记录', () async {
      await dao.upsertProgress(
        testReadingProgress(id: 'p-1', bookId: 'book-1', currentChapter: 1),
      );

      await dao.upsertProgress(
        testReadingProgress(id: 'p-1', bookId: 'book-1', currentChapter: 5),
      );

      final result = await dao.getById('p-1');
      expect(result!.currentChapter, 5);
    });
  });
}
