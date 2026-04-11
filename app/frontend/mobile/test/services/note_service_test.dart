/// NoteService 单元测试
///
/// 使用内存数据库测试笔记创建、删除和分组逻辑。
import 'package:flutter_test/flutter_test.dart';

import 'package:ai_reader/database/database.dart';
import 'package:ai_reader/database/daos/note_dao.dart';
import 'package:ai_reader/services/note_service.dart';

import '../database/engine/test_helpers.dart';

void main() {
  late AppDatabase db;
  late NoteDao noteDao;
  late NoteService service;

  setUp(() {
    db = createTestDatabase();
    noteDao = NoteDao(db);
    service = NoteService(noteDao: noteDao);
  });

  tearDown(() async {
    await db.close();
  });

  group('NoteService', () {
    test('createHighlight 应创建高亮标注', () async {
      await service.createHighlight(
        'book-1',
        1,
        '被标记的文本',
        0.1,
        0.2,
        color: 'amber',
      );

      final notes = await noteDao.getNotesByBookId('book-1');

      expect(notes, hasLength(1));
      expect(notes.first.noteType, 'highlight');
      expect(notes.first.highlight, '被标记的文本');
      expect(notes.first.color, 'amber');
      expect(notes.first.positionStart, 0.1);
      expect(notes.first.positionEnd, 0.2);
    });

    test('createNote 应创建文字笔记', () async {
      await service.createNote('book-1', 2, '这是一段笔记', highlight: '原文引用');

      final notes = await noteDao.getNotesByBookId('book-1');

      expect(notes, hasLength(1));
      expect(notes.first.noteType, 'note');
      expect(notes.first.content, '这是一段笔记');
      expect(notes.first.highlight, '原文引用');
    });

    test('deleteNote 应软删除笔记', () async {
      await service.createNote('book-1', 1, '将被删除的笔记');
      final notes = await noteDao.getNotesByBookId('book-1');
      final noteId = notes.first.id;

      await service.deleteNote(noteId);

      final remaining = await noteDao.getNotesByBookId('book-1');
      expect(remaining, isEmpty);
    });

    test('getNotesByBookGrouped 应按章节分组', () async {
      await service.createNote('book-1', 1, '第一章笔记 A');
      await service.createNote('book-1', 1, '第一章笔记 B');
      await service.createNote('book-1', 2, '第二章笔记');

      final grouped = await service.getNotesByBookGrouped('book-1');

      expect(grouped.keys, containsAll([1, 2]));
      expect(grouped[1], hasLength(2));
      expect(grouped[2], hasLength(1));
    });

    test('getNotesByBookGrouped 无 chapterIndex 的笔记归入 0', () async {
      // 直接使用 DAO 插入无 chapterIndex 的笔记
      await noteDao.upsert(testNote(id: 'n-no-ch', bookId: 'book-1'));

      final grouped = await service.getNotesByBookGrouped('book-1');

      expect(grouped.containsKey(0), isTrue);
      expect(grouped[0], hasLength(1));
    });
  });
}
