/// 创作数据访问对象
///
/// 封装创作表的本地 CRUD 操作。
/// 通过引擎 Mixin 获得通用 CRUD、软删除、同步标记能力，
/// 提供按状态筛选和全量监听能力。
library;

import 'package:drift/drift.dart';

import '../database.dart';
import '../engine/base_dao_mixin.dart';
import '../engine/soft_delete_mixin.dart';
import '../engine/sync_mixin.dart';
import '../tables/creations.dart';

part 'creation_dao.g.dart';

/// 创作 DAO — 本地数据库操作
///
/// 混入引擎 Mixin 后自动获得：
/// - CrudMixin: getById, getAll, watchAll, upsert, replaceEntry, hardDeleteById
/// - SoftDeleteMixin: softDelete, selectActive, getAllActive, watchAllActive
/// - SyncMixin: getUnsynced, markSynced, markAllSynced
@DriftAccessor(tables: [Creations])
class CreationDao extends DatabaseAccessor<AppDatabase>
    with
        _$CreationDaoMixin,
        CrudMixin<Creations, CreationEntry>,
        SoftDeleteMixin<Creations, CreationEntry>,
        SyncMixin<Creations, CreationEntry> {
  CreationDao(super.db);

  // ==================== 引擎接线 ====================

  @override
  TableInfo<Creations, CreationEntry> get tableRef => creations;

  @override
  Column<String> Function(Creations tbl) get idColumn =>
      (t) => t.id;

  @override
  Column<DateTime> Function(Creations tbl) get updatedAtColumn =>
      (t) => t.updatedAt;

  @override
  Column<DateTime> Function(Creations tbl) get deletedAtColumn =>
      (t) => t.deletedAt;

  @override
  Column<bool> Function(Creations tbl) get needsSyncColumn =>
      (t) => t.needsSync;

  // ==================== 业务专属查询 ====================

  /// 按状态筛选未删除的创作，按更新时间倒序
  Future<List<CreationEntry>> getCreationsByStatus(String status) {
    return (selectActive()
          ..where((c) => c.status.equals(status))
          ..orderBy([(c) => OrderingTerm.desc(c.updatedAt)]))
        .get();
  }

  /// 监听所有未删除的创作，按更新时间倒序
  Stream<List<CreationEntry>> watchAllCreations() {
    return (selectActive()..orderBy([(c) => OrderingTerm.desc(c.updatedAt)]))
        .watch();
  }
}
