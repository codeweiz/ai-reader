/// 笔记服务
///
/// 封装笔记/标注的业务逻辑。
/// 提供高亮标注、笔记创建、按章节分组等操作。
library;

import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

import '../core/constants.dart';
import '../database/daos/note_dao.dart';
import '../database/database.dart';

/// UUID 生成器
const _uuid = Uuid();

/// 笔记服务 — 本地业务操作
class NoteService {
  NoteService({required NoteDao noteDao}) : _noteDao = noteDao;

  final NoteDao _noteDao;

  /// 创建高亮标注
  Future<void> createHighlight(
    String bookId,
    int chapterIndex,
    String highlight,
    double positionStart,
    double positionEnd, {
    String? color,
  }) {
    final now = DateTime.now();
    return _noteDao.upsert(
      NotesCompanion.insert(
        id: _uuid.v4(),
        bookId: bookId,
        chapterIndex: Value(chapterIndex),
        content: highlight,
        highlight: Value(highlight),
        positionStart: Value(positionStart),
        positionEnd: Value(positionEnd),
        noteType: NoteType.highlight,
        color: Value(color),
        createdAt: now,
        updatedAt: now,
      ),
    );
  }

  /// 创建文字笔记
  Future<void> createNote(
    String bookId,
    int chapterIndex,
    String content, {
    String? highlight,
    double? positionStart,
    double? positionEnd,
  }) {
    final now = DateTime.now();
    return _noteDao.upsert(
      NotesCompanion.insert(
        id: _uuid.v4(),
        bookId: bookId,
        chapterIndex: Value(chapterIndex),
        content: content,
        highlight: Value(highlight),
        positionStart: Value(positionStart),
        positionEnd: Value(positionEnd),
        noteType: NoteType.note,
        createdAt: now,
        updatedAt: now,
      ),
    );
  }

  /// 删除笔记（软删除）
  Future<void> deleteNote(String id) {
    return _noteDao.softDelete(id);
  }

  /// 按章节分组获取书籍的所有笔记
  Future<Map<int, List<NoteEntry>>> getNotesByBookGrouped(String bookId) async {
    final notes = await _noteDao.getNotesByBookId(bookId);
    final grouped = <int, List<NoteEntry>>{};
    for (final note in notes) {
      final chapter = note.chapterIndex ?? 0;
      grouped.putIfAbsent(chapter, () => []).add(note);
    }
    return grouped;
  }
}
