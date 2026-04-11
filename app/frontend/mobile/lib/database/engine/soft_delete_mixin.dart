/// 软删除操作 Mixin
///
/// 提供 softDelete、selectActive（排除已删除行的查询起点）、
/// getAllActive、watchAllActive。
/// 依赖 CrudMixin，需在其之后混入。
library;

import 'package:drift/drift.dart';

import '../database.dart';
import 'base_dao_mixin.dart';

/// 软删除 Mixin
///
/// 混入后自动获得软删除相关操作。
/// softDelete 会同时设置 deletedAt 和 needsSync，
/// selectActive 返回排除已删除行的查询起点，可与业务 where 组合。
mixin SoftDeleteMixin<T extends Table, D extends DataClass>
    on DatabaseAccessor<AppDatabase>, CrudMixin<T, D> {
  /// deletedAt 列访问器（使用 Column 类型兼容 DSL 表定义）
  Column<DateTime> Function(T tbl) get deletedAtColumn;

  /// needsSync 列访问器（使用 Column 类型兼容 DSL 表定义）
  Column<bool> Function(T tbl) get needsSyncColumn;

  /// 软删除：设 deletedAt = now(), needsSync = true, updatedAt = now()
  Future<int> softDelete(String id) {
    return (update(tableRef)..where((t) => idColumn(t).equals(id))).write(
      RawValuesInsertable({
        'deleted_at': Variable<DateTime>(DateTime.now()),
        'needs_sync': const Variable<bool>(true),
        'updated_at': Variable<DateTime>(DateTime.now()),
      }),
    );
  }

  /// 构建排除已删除行的查询（业务查询的起点）
  SimpleSelectStatement<T, D> selectActive() {
    return select(tableRef)..where((t) => deletedAtColumn(t).isNull());
  }

  /// 所有未删除行，按 updatedAt 倒序
  Future<List<D>> getAllActive() {
    return (selectActive()
          ..orderBy([(t) => OrderingTerm.desc(updatedAtColumn(t))]))
        .get();
  }

  /// 监听所有未删除行
  Stream<List<D>> watchAllActive() {
    return (selectActive()
          ..orderBy([(t) => OrderingTerm.desc(updatedAtColumn(t))]))
        .watch();
  }
}
