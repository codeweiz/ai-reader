/// 书籍章节数据访问对象
///
/// 封装章节表的本地 CRUD 操作。
/// 通过引擎 Mixin 获得通用 CRUD 和同步标记能力。
/// 注意：章节表无 SoftDeleteMixin（无 deletedAt 列），
/// 删除操作使用硬删除。
library;

import 'package:drift/drift.dart';

import '../database.dart';
import '../engine/base_dao_mixin.dart';
import '../engine/sync_mixin.dart';
import '../tables/book_chapters.dart';

part 'book_chapter_dao.g.dart';

/// 章节 DAO — 本地数据库操作
///
/// 混入引擎 Mixin 后自动获得：
/// - CrudMixin: getById, getAll, watchAll, upsert, replaceEntry, hardDeleteById
/// - SyncMixin: getUnsynced, markSynced, markAllSynced
///
/// 注意：无 SoftDeleteMixin，章节随书籍生命周期管理，
/// 删除书籍时硬删除所有关联章节。
@DriftAccessor(tables: [BookChapters])
class BookChapterDao extends DatabaseAccessor<AppDatabase>
    with
        _$BookChapterDaoMixin,
        CrudMixin<BookChapters, BookChapterEntry>,
        SyncMixin<BookChapters, BookChapterEntry> {
  BookChapterDao(super.db);

  // ==================== 引擎接线 ====================

  @override
  TableInfo<BookChapters, BookChapterEntry> get tableRef => bookChapters;

  @override
  Column<String> Function(BookChapters tbl) get idColumn =>
      (t) => t.id;

  @override
  Column<DateTime> Function(BookChapters tbl) get updatedAtColumn =>
      (t) => t.updatedAt;

  @override
  Column<bool> Function(BookChapters tbl) get needsSyncColumn =>
      (t) => t.needsSync;

  // ==================== 业务专属查询 ====================

  /// 按书籍 ID 查询所有章节，按章节索引排序
  Future<List<BookChapterEntry>> getChaptersByBookId(String bookId) {
    return (select(bookChapters)
          ..where((c) => c.bookId.equals(bookId))
          ..orderBy([(c) => OrderingTerm.asc(c.chapterIndex)]))
        .get();
  }

  /// 监听指定书籍的章节列表变化
  Stream<List<BookChapterEntry>> watchChaptersByBookId(String bookId) {
    return (select(bookChapters)
          ..where((c) => c.bookId.equals(bookId))
          ..orderBy([(c) => OrderingTerm.asc(c.chapterIndex)]))
        .watch();
  }

  /// 获取顶层章节（parentId 为 null），按章节索引排序
  Future<List<BookChapterEntry>> getTopLevelChapters(String bookId) {
    return (select(bookChapters)
          ..where((c) => c.bookId.equals(bookId) & c.parentId.isNull())
          ..orderBy([(c) => OrderingTerm.asc(c.chapterIndex)]))
        .get();
  }

  /// 批量插入章节
  Future<void> insertChapters(List<BookChaptersCompanion> entries) {
    return batch((b) {
      b.insertAll(bookChapters, entries);
    });
  }

  /// 按书籍 ID 硬删除所有章节
  Future<int> deleteChaptersByBookId(String bookId) {
    return (delete(bookChapters)..where((c) => c.bookId.equals(bookId))).go();
  }
}
