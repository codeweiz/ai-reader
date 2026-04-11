/// 书签数据访问对象
///
/// 封装书签表的本地 CRUD 操作。
/// 通过引擎 Mixin 获得通用 CRUD、软删除、同步标记能力，
/// 仅保留业务专属查询方法。
library;

import 'package:drift/drift.dart';

import '../database.dart';
import '../engine/base_dao_mixin.dart';
import '../engine/soft_delete_mixin.dart';
import '../engine/sync_mixin.dart';
import '../tables/bookmarks.dart';

part 'bookmark_dao.g.dart';

/// 书签 DAO — 本地数据库操作
///
/// 混入引擎 Mixin 后自动获得：
/// - CrudMixin: getById, getAll, watchAll, upsert, replaceEntry, hardDeleteById
/// - SoftDeleteMixin: softDelete, selectActive, getAllActive, watchAllActive
/// - SyncMixin: getUnsynced, markSynced, markAllSynced
///
/// 业务专属方法使用 selectActive() 作为查询起点，
/// 自动排除已软删除的书签。
@DriftAccessor(tables: [Bookmarks])
class BookmarkDao extends DatabaseAccessor<AppDatabase>
    with
        _$BookmarkDaoMixin,
        CrudMixin<Bookmarks, BookmarkEntry>,
        SoftDeleteMixin<Bookmarks, BookmarkEntry>,
        SyncMixin<Bookmarks, BookmarkEntry> {
  BookmarkDao(super.db);

  // ==================== 引擎接线 ====================

  @override
  TableInfo<Bookmarks, BookmarkEntry> get tableRef => bookmarks;

  @override
  Column<String> Function(Bookmarks tbl) get idColumn =>
      (t) => t.id;

  @override
  Column<DateTime> Function(Bookmarks tbl) get updatedAtColumn =>
      (t) => t.updatedAt;

  @override
  Column<DateTime> Function(Bookmarks tbl) get deletedAtColumn =>
      (t) => t.deletedAt;

  @override
  Column<bool> Function(Bookmarks tbl) get needsSyncColumn =>
      (t) => t.needsSync;

  // ==================== 业务专属查询 ====================

  /// 按书籍 ID 查询未删除的书签，按位置排序
  Future<List<BookmarkEntry>> getBookmarksByBookId(String bookId) {
    return (selectActive()
          ..where((b) => b.bookId.equals(bookId))
          ..orderBy([(b) => OrderingTerm.asc(b.position)]))
        .get();
  }

  /// 监听指定书籍的书签列表变化
  Stream<List<BookmarkEntry>> watchBookmarksByBookId(String bookId) {
    return (selectActive()
          ..where((b) => b.bookId.equals(bookId))
          ..orderBy([(b) => OrderingTerm.asc(b.position)]))
        .watch();
  }
}
