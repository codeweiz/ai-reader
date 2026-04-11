/// 阅读统计数据访问对象
///
/// 封装阅读统计表的本地 CRUD 操作。
/// 通过引擎 Mixin 获得通用 CRUD、软删除、同步标记能力，
/// 仅保留业务专属查询方法。
library;

import 'package:drift/drift.dart';

import '../database.dart';
import '../engine/base_dao_mixin.dart';
import '../engine/soft_delete_mixin.dart';
import '../engine/sync_mixin.dart';
import '../tables/reading_stats.dart';

part 'reading_stats_dao.g.dart';

/// 阅读统计 DAO — 本地数据库操作
///
/// 混入引擎 Mixin 后自动获得：
/// - CrudMixin: getById, getAll, watchAll, upsert, replaceEntry, hardDeleteById
/// - SoftDeleteMixin: softDelete, selectActive, getAllActive, watchAllActive
/// - SyncMixin: getUnsynced, markSynced, markAllSynced
@DriftAccessor(tables: [ReadingStatsEntries])
class ReadingStatsDao extends DatabaseAccessor<AppDatabase>
    with
        _$ReadingStatsDaoMixin,
        CrudMixin<ReadingStatsEntries, ReadingStatsEntry>,
        SoftDeleteMixin<ReadingStatsEntries, ReadingStatsEntry>,
        SyncMixin<ReadingStatsEntries, ReadingStatsEntry> {
  ReadingStatsDao(super.db);

  // ==================== 引擎接线 ====================

  @override
  TableInfo<ReadingStatsEntries, ReadingStatsEntry> get tableRef =>
      readingStatsEntries;

  @override
  Column<String> Function(ReadingStatsEntries tbl) get idColumn =>
      (t) => t.id;

  @override
  Column<DateTime> Function(ReadingStatsEntries tbl) get updatedAtColumn =>
      (t) => t.updatedAt;

  @override
  Column<DateTime> Function(ReadingStatsEntries tbl) get deletedAtColumn =>
      (t) => t.deletedAt;

  @override
  Column<bool> Function(ReadingStatsEntries tbl) get needsSyncColumn =>
      (t) => t.needsSync;

  // ==================== 业务专属查询 ====================

  /// 按书籍 ID 查询未删除的阅读统计
  Future<ReadingStatsEntry?> getStatsByBookId(String bookId) {
    return (selectActive()..where((s) => s.bookId.equals(bookId)))
        .getSingleOrNull();
  }

  /// 监听指定书籍的阅读统计变化
  Stream<ReadingStatsEntry?> watchStatsByBookId(String bookId) {
    return (selectActive()..where((s) => s.bookId.equals(bookId)))
        .watchSingleOrNull();
  }

  /// 插入或更新阅读统计
  Future<void> upsertStats(ReadingStatsEntriesCompanion entry) {
    return into(readingStatsEntries).insertOnConflictUpdate(entry);
  }
}
