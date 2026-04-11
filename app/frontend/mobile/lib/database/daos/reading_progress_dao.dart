/// 阅读进度数据访问对象
///
/// 封装阅读进度表的本地 CRUD 操作。
/// 通过引擎 Mixin 获得通用 CRUD、软删除、同步标记能力，
/// 提供高频轻量的位置更新和阅读时长累加方法。
library;

import 'package:drift/drift.dart';

import '../database.dart';
import '../engine/base_dao_mixin.dart';
import '../engine/soft_delete_mixin.dart';
import '../engine/sync_mixin.dart';
import '../tables/reading_progress.dart';

part 'reading_progress_dao.g.dart';

/// 阅读进度 DAO — 本地数据库操作
///
/// 混入引擎 Mixin 后自动获得：
/// - CrudMixin: getById, getAll, watchAll, upsert, replaceEntry, hardDeleteById
/// - SoftDeleteMixin: softDelete, selectActive, getAllActive, watchAllActive
/// - SyncMixin: getUnsynced, markSynced, markAllSynced
///
/// 业务专属方法：
/// - getProgressByBookId / watchProgressByBookId: 按书籍查询进度
/// - getAllActiveProgress / watchAllActiveProgress: 按最后阅读时间排序
/// - upsertProgress: 插入或更新进度
/// - updatePosition: 轻量位置更新（高频操作）
/// - addReadingTime: SQL 累加阅读时长
@DriftAccessor(tables: [ReadingProgressEntries])
class ReadingProgressDao extends DatabaseAccessor<AppDatabase>
    with
        _$ReadingProgressDaoMixin,
        CrudMixin<ReadingProgressEntries, ReadingProgressEntry>,
        SoftDeleteMixin<ReadingProgressEntries, ReadingProgressEntry>,
        SyncMixin<ReadingProgressEntries, ReadingProgressEntry> {
  ReadingProgressDao(super.db);

  // ==================== 引擎接线 ====================

  @override
  TableInfo<ReadingProgressEntries, ReadingProgressEntry> get tableRef =>
      readingProgressEntries;

  @override
  Column<String> Function(ReadingProgressEntries tbl) get idColumn =>
      (t) => t.id;

  @override
  Column<DateTime> Function(ReadingProgressEntries tbl) get updatedAtColumn =>
      (t) => t.updatedAt;

  @override
  Column<DateTime> Function(ReadingProgressEntries tbl) get deletedAtColumn =>
      (t) => t.deletedAt;

  @override
  Column<bool> Function(ReadingProgressEntries tbl) get needsSyncColumn =>
      (t) => t.needsSync;

  // ==================== 业务专属查询 ====================

  /// 按书籍 ID 查询未删除的阅读进度
  Future<ReadingProgressEntry?> getProgressByBookId(String bookId) {
    return (selectActive()..where((p) => p.bookId.equals(bookId)))
        .getSingleOrNull();
  }

  /// 监听指定书籍的阅读进度变化
  Stream<ReadingProgressEntry?> watchProgressByBookId(String bookId) {
    return (selectActive()..where((p) => p.bookId.equals(bookId)))
        .watchSingleOrNull();
  }

  /// 获取所有未删除的阅读进度，按最后阅读时间倒序
  Future<List<ReadingProgressEntry>> getAllActiveProgress() {
    return (selectActive()..orderBy([(p) => OrderingTerm.desc(p.lastReadAt)]))
        .get();
  }

  /// 监听所有未删除的阅读进度，按最后阅读时间倒序
  Stream<List<ReadingProgressEntry>> watchAllActiveProgress() {
    return (selectActive()..orderBy([(p) => OrderingTerm.desc(p.lastReadAt)]))
        .watch();
  }

  /// 插入或更新阅读进度
  Future<void> upsertProgress(ReadingProgressEntriesCompanion entry) {
    return into(readingProgressEntries).insertOnConflictUpdate(entry);
  }

  /// 轻量位置更新（高频操作，仅更新位置和同步标记）
  Future<void> updatePosition(String bookId, int chapter, double position) {
    return (update(
      readingProgressEntries,
    )..where((p) => p.bookId.equals(bookId))).write(
      RawValuesInsertable({
        'current_chapter': Variable<int>(chapter),
        'current_position': Variable<double>(position),
        'last_read_at': Variable<DateTime>(DateTime.now()),
        'updated_at': Variable<DateTime>(DateTime.now()),
        'needs_sync': const Variable<bool>(true),
      }),
    );
  }

  /// 累加阅读时长（使用 SQL 表达式原子累加）
  Future<void> addReadingTime(String bookId, int seconds) {
    final now = DateTime.now().millisecondsSinceEpoch ~/ 1000;
    return customStatement(
      'UPDATE reading_progress_entries '
      'SET total_reading_seconds = total_reading_seconds + ?, '
      'last_read_at = ?, updated_at = ?, needs_sync = 1 '
      'WHERE book_id = ? AND deleted_at IS NULL',
      [seconds, now, now, bookId],
    );
  }
}
