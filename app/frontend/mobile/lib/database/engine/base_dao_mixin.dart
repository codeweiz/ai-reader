/// 通用 CRUD 操作 Mixin
///
/// 业务 DAO 混入此 Mixin 后获得标准 CRUD 操作：
/// getById、getAll、watchAll、upsert、replaceEntry、hardDeleteById。
/// 子类需实现 tableRef、idColumn、updatedAtColumn。
library;

import 'package:drift/drift.dart';

import '../database.dart';

/// 通用 CRUD Mixin
///
/// 为所有业务 DAO 提供基础增删改查能力。
/// 使用时混入 `CrudMixin<T, D>`，并实现三个抽象 getter。
mixin CrudMixin<T extends Table, D extends DataClass>
    on DatabaseAccessor<AppDatabase> {
  /// 子类必须返回具体表引用（如 books, bookmarks）
  TableInfo<T, D> get tableRef;

  /// id 列访问器（使用 Column 类型兼容 DSL 表定义）
  Column<String> Function(T tbl) get idColumn;

  /// updatedAt 列访问器（使用 Column 类型兼容 DSL 表定义）
  Column<DateTime> Function(T tbl) get updatedAtColumn;

  /// 按 ID 查询单条
  Future<D?> getById(String id) {
    return (select(
      tableRef,
    )..where((t) => idColumn(t).equals(id))).getSingleOrNull();
  }

  /// 查询所有，按 updatedAt 倒序
  Future<List<D>> getAll() {
    return (select(
      tableRef,
    )..orderBy([(t) => OrderingTerm.desc(updatedAtColumn(t))])).get();
  }

  /// 监听所有行变化
  Stream<List<D>> watchAll() {
    return (select(
      tableRef,
    )..orderBy([(t) => OrderingTerm.desc(updatedAtColumn(t))])).watch();
  }

  /// 插入或冲突更新（upsert）
  Future<void> upsert(Insertable<D> entry) {
    return into(tableRef).insertOnConflictUpdate(entry);
  }

  /// 全量替换更新
  Future<bool> replaceEntry(Insertable<D> entry) {
    return update(tableRef).replace(entry);
  }

  /// 硬删除
  Future<int> hardDeleteById(String id) {
    return (delete(tableRef)..where((t) => idColumn(t).equals(id))).go();
  }
}
