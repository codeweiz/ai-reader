/// 书籍数据访问对象
///
/// 封装书籍表的本地 CRUD 操作。
/// 通过引擎 Mixin 获得通用 CRUD、软删除、同步标记能力，
/// 仅保留业务专属查询方法。
library;

import 'package:drift/drift.dart';

import '../database.dart';
import '../engine/base_dao_mixin.dart';
import '../engine/soft_delete_mixin.dart';
import '../engine/sync_mixin.dart';
import '../tables/books.dart';

part 'book_dao.g.dart';

/// 书籍 DAO — 本地数据库操作
///
/// 混入引擎 Mixin 后自动获得：
/// - CrudMixin: getById, getAll, watchAll, upsert, replaceEntry, hardDeleteById
/// - SoftDeleteMixin: softDelete, selectActive, getAllActive, watchAllActive
/// - SyncMixin: getUnsynced, markSynced, markAllSynced
///
/// 业务专属方法使用 selectActive() 作为查询起点，
/// 自动排除已软删除的书籍。
@DriftAccessor(tables: [Books])
class BookDao extends DatabaseAccessor<AppDatabase>
    with
        _$BookDaoMixin,
        CrudMixin<Books, BookEntry>,
        SoftDeleteMixin<Books, BookEntry>,
        SyncMixin<Books, BookEntry> {
  BookDao(super.db);

  // ==================== 引擎接线 ====================

  @override
  TableInfo<Books, BookEntry> get tableRef => books;

  @override
  Column<String> Function(Books tbl) get idColumn =>
      (t) => t.id;

  @override
  Column<DateTime> Function(Books tbl) get updatedAtColumn =>
      (t) => t.updatedAt;

  @override
  Column<DateTime> Function(Books tbl) get deletedAtColumn =>
      (t) => t.deletedAt;

  @override
  Column<bool> Function(Books tbl) get needsSyncColumn =>
      (t) => t.needsSync;

  // ==================== 业务专属查询 ====================

  /// 按分类查询未删除的书籍
  Future<List<BookEntry>> getBooksByCategory(String category) {
    return (selectActive()..where((b) => b.category.equals(category))).get();
  }

  /// 搜索未删除的书籍（按书名或作者模糊匹配）
  Future<List<BookEntry>> searchBooks(String query) {
    final pattern = '%$query%';
    return (selectActive()
          ..where((b) => b.title.like(pattern) | b.author.like(pattern)))
        .get();
  }
}
