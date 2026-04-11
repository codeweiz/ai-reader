/// 笔记数据访问对象
///
/// 封装笔记/标注表的本地 CRUD 操作。
/// 通过引擎 Mixin 获得通用 CRUD、软删除、同步标记能力，
/// 提供按书籍、章节、类型的业务查询和全文搜索。
library;

import 'package:drift/drift.dart';

import '../database.dart';
import '../engine/base_dao_mixin.dart';
import '../engine/soft_delete_mixin.dart';
import '../engine/sync_mixin.dart';
import '../tables/notes.dart';

part 'note_dao.g.dart';

/// 笔记 DAO — 本地数据库操作
///
/// 混入引擎 Mixin 后自动获得：
/// - CrudMixin: getById, getAll, watchAll, upsert, replaceEntry, hardDeleteById
/// - SoftDeleteMixin: softDelete, selectActive, getAllActive, watchAllActive
/// - SyncMixin: getUnsynced, markSynced, markAllSynced
@DriftAccessor(tables: [Notes])
class NoteDao extends DatabaseAccessor<AppDatabase>
    with
        _$NoteDaoMixin,
        CrudMixin<Notes, NoteEntry>,
        SoftDeleteMixin<Notes, NoteEntry>,
        SyncMixin<Notes, NoteEntry> {
  NoteDao(super.db);

  // ==================== 引擎接线 ====================

  @override
  TableInfo<Notes, NoteEntry> get tableRef => notes;

  @override
  Column<String> Function(Notes tbl) get idColumn =>
      (t) => t.id;

  @override
  Column<DateTime> Function(Notes tbl) get updatedAtColumn =>
      (t) => t.updatedAt;

  @override
  Column<DateTime> Function(Notes tbl) get deletedAtColumn =>
      (t) => t.deletedAt;

  @override
  Column<bool> Function(Notes tbl) get needsSyncColumn =>
      (t) => t.needsSync;

  // ==================== 业务专属查询 ====================

  /// 按书籍 ID 查询未删除的笔记，按创建时间倒序
  Future<List<NoteEntry>> getNotesByBookId(String bookId) {
    return (selectActive()
          ..where((n) => n.bookId.equals(bookId))
          ..orderBy([(n) => OrderingTerm.desc(n.createdAt)]))
        .get();
  }

  /// 监听指定书籍的笔记列表变化
  Stream<List<NoteEntry>> watchNotesByBookId(String bookId) {
    return (selectActive()
          ..where((n) => n.bookId.equals(bookId))
          ..orderBy([(n) => OrderingTerm.desc(n.createdAt)]))
        .watch();
  }

  /// 按书籍 ID 和章节索引查询笔记
  Future<List<NoteEntry>> getNotesByChapter(String bookId, int chapterIndex) {
    return (selectActive()
          ..where(
            (n) =>
                n.bookId.equals(bookId) & n.chapterIndex.equals(chapterIndex),
          )
          ..orderBy([(n) => OrderingTerm.asc(n.positionStart)]))
        .get();
  }

  /// 按书籍 ID 和笔记类型查询
  Future<List<NoteEntry>> getNotesByType(String bookId, String noteType) {
    return (selectActive()
          ..where((n) => n.bookId.equals(bookId) & n.noteType.equals(noteType))
          ..orderBy([(n) => OrderingTerm.desc(n.createdAt)]))
        .get();
  }

  /// 全文搜索笔记内容
  Future<List<NoteEntry>> searchNotes(String query) {
    final pattern = '%$query%';
    return (selectActive()
          ..where((n) => n.content.like(pattern))
          ..orderBy([(n) => OrderingTerm.desc(n.createdAt)]))
        .get();
  }

  /// 统计指定书籍的笔记数量
  Future<int> countNotesByBookId(String bookId) async {
    final results =
        await (selectActive()..where((n) => n.bookId.equals(bookId))).get();
    return results.length;
  }
}
