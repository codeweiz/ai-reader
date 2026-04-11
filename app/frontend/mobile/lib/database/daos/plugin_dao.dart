/// 插件数据访问对象
///
/// 封装插件表的本地 CRUD 操作。
/// 通过引擎 Mixin 获得通用 CRUD、软删除、同步标记能力，
/// 仅保留业务专属查询方法。
library;

import 'package:drift/drift.dart';

import '../database.dart';
import '../engine/base_dao_mixin.dart';
import '../engine/soft_delete_mixin.dart';
import '../engine/sync_mixin.dart';
import '../tables/plugins.dart';

part 'plugin_dao.g.dart';

/// 插件 DAO — 本地数据库操作
///
/// 混入引擎 Mixin 后自动获得：
/// - CrudMixin: getById, getAll, watchAll, upsert, replaceEntry, hardDeleteById
/// - SoftDeleteMixin: softDelete, selectActive, getAllActive, watchAllActive
/// - SyncMixin: getUnsynced, markSynced, markAllSynced
@DriftAccessor(tables: [Plugins])
class PluginDao extends DatabaseAccessor<AppDatabase>
    with
        _$PluginDaoMixin,
        CrudMixin<Plugins, PluginEntry>,
        SoftDeleteMixin<Plugins, PluginEntry>,
        SyncMixin<Plugins, PluginEntry> {
  PluginDao(super.db);

  // ==================== 引擎接线 ====================

  @override
  TableInfo<Plugins, PluginEntry> get tableRef => plugins;

  @override
  Column<String> Function(Plugins tbl) get idColumn =>
      (t) => t.id;

  @override
  Column<DateTime> Function(Plugins tbl) get updatedAtColumn =>
      (t) => t.updatedAt;

  @override
  Column<DateTime> Function(Plugins tbl) get deletedAtColumn =>
      (t) => t.deletedAt;

  @override
  Column<bool> Function(Plugins tbl) get needsSyncColumn =>
      (t) => t.needsSync;

  // ==================== 业务专属查询 ====================

  /// 获取所有已启用且未删除的插件
  Future<List<PluginEntry>> getEnabledPlugins() {
    return (selectActive()..where((p) => p.isEnabled.equals(true))).get();
  }

  /// 监听所有已启用且未删除的插件列表变化
  Stream<List<PluginEntry>> watchEnabledPlugins() {
    return (selectActive()..where((p) => p.isEnabled.equals(true))).watch();
  }
}
