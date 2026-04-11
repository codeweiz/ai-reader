/// NoteDao 单元测试
///
/// 使用 NativeDatabase.memory() 内存数据库测试所有 DAO 方法。
import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:flutter_test/flutter_test.dart';

import 'package:ai_reader/database/database.dart';
import 'package:ai_reader/database/daos/note_dao.dart';

import '../engine/test_helpers.dart';

void main() {
  late AppDatabase db;
  late NoteDao dao;

  setUp(() {
    db = createTestDatabase();
    dao = NoteDao(db);
  });

  tearDown(() async {
    await db.close();
  });

  group('NoteDao', () {
    test('插入笔记后应能查询到', () async {
      await dao.upsert(testNote());

      final all = await dao.getAllActive();

      expect(all, hasLength(1));
      expect(all.first.id, 'test-note-1');
      expect(all.first.content, '测试笔记内容');
    });

    test('按书籍 ID 查询应返回匹配笔记', () async {
      await dao.upsert(testNote(id: 'n-1', bookId: 'book-a'));
      await dao.upsert(testNote(id: 'n-2', bookId: 'book-b'));
      await dao.upsert(testNote(id: 'n-3', bookId: 'book-a'));

      final result = await dao.getNotesByBookId('book-a');

      expect(result, hasLength(2));
      expect(result.every((n) => n.bookId == 'book-a'), isTrue);
    });

    test('按章节查询应返回匹配笔记', () async {
      await dao.upsert(testNote(id: 'n-1', bookId: 'book-a', chapterIndex: 1));
      await dao.upsert(testNote(id: 'n-2', bookId: 'book-a', chapterIndex: 2));
      await dao.upsert(testNote(id: 'n-3', bookId: 'book-a', chapterIndex: 1));

      final result = await dao.getNotesByChapter('book-a', 1);

      expect(result, hasLength(2));
    });

    test('按类型查询应返回匹配笔记', () async {
      await dao.upsert(
        testNote(id: 'n-h', bookId: 'book-a', noteType: 'highlight'),
      );
      await dao.upsert(testNote(id: 'n-n', bookId: 'book-a', noteType: 'note'));

      final highlights = await dao.getNotesByType('book-a', 'highlight');

      expect(highlights, hasLength(1));
      expect(highlights.first.noteType, 'highlight');
    });

    test('搜索笔记应按内容模糊匹配', () async {
      await dao.upsert(testNote(id: 'n-1', content: 'Flutter 是一个跨平台框架'));
      await dao.upsert(testNote(id: 'n-2', content: 'Dart 是一门编程语言'));

      final results = await dao.searchNotes('Flutter');

      expect(results, hasLength(1));
      expect(results.first.content, contains('Flutter'));
    });

    test('countNotesByBookId 应返回正确数量', () async {
      await dao.upsert(testNote(id: 'n-1', bookId: 'book-a'));
      await dao.upsert(testNote(id: 'n-2', bookId: 'book-a'));
      await dao.upsert(testNote(id: 'n-3', bookId: 'book-b'));

      final count = await dao.countNotesByBookId('book-a');

      expect(count, 2);
    });

    test('软删除后应不计入 countNotesByBookId', () async {
      await dao.upsert(testNote(id: 'n-1', bookId: 'book-a'));
      await dao.upsert(testNote(id: 'n-2', bookId: 'book-a'));

      await dao.softDelete('n-1');

      final count = await dao.countNotesByBookId('book-a');
      expect(count, 1);
    });

    test('watchNotesByBookId 应在数据变化时发出新事件', () async {
      final stream = dao.watchNotesByBookId('book-a');

      expect(await stream.first, isEmpty);

      await dao.upsert(testNote(id: 'n-w', bookId: 'book-a'));
      final after = await stream.first;
      expect(after, hasLength(1));
    });
  });
}
