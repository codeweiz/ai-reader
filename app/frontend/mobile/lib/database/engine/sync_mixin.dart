/// 同步标记操作 Mixin
///
/// 提供 getUnsynced、markSynced、markAllSynced。
/// 依赖 CrudMixin，需在其之后混入。
library;

import 'package:drift/drift.dart';

import '../database.dart';
import 'base_dao_mixin.dart';

/// 同步标记 Mixin
///
/// 混入后自动获得同步状态管理能力。
/// 同步引擎通过 getUnsynced 获取待同步行，
/// 同步完成后通过 markSynced/markAllSynced 清除标记。
mixin SyncMixin<T extends Table, D extends DataClass>
    on DatabaseAccessor<AppDatabase>, CrudMixin<T, D> {
  /// needsSync 列访问器（使用 Column 类型兼容 DSL 表定义）
  Column<bool> Function(T tbl) get needsSyncColumn;

  /// 查询所有需要同步的行
  Future<List<D>> getUnsynced({int? limit}) {
    final query = select(tableRef)
      ..where((t) => needsSyncColumn(t).equals(true));
    if (limit != null) {
      query.limit(limit);
    }
    return query.get();
  }

  /// 标记单条已同步
  Future<int> markSynced(String id) {
    return (update(tableRef)..where((t) => idColumn(t).equals(id))).write(
      RawValuesInsertable({'needs_sync': const Variable<bool>(false)}),
    );
  }

  /// 批量标记已同步
  ///
  /// 在事务中逐条更新，保证原子性。
  Future<void> markAllSynced(List<String> ids) {
    return transaction(() async {
      for (final id in ids) {
        await markSynced(id);
      }
    });
  }
}
