/// 生词本数据访问对象
///
/// 封装生词本表的本地 CRUD 操作。
/// 通过引擎 Mixin 获得通用 CRUD、软删除、同步标记能力，
/// 提供间隔复习队列和掌握度更新方法。
library;

import 'package:drift/drift.dart';

import '../database.dart';
import '../engine/base_dao_mixin.dart';
import '../engine/soft_delete_mixin.dart';
import '../engine/sync_mixin.dart';
import '../tables/vocabulary.dart';

part 'vocabulary_dao.g.dart';

/// 生词本 DAO — 本地数据库操作
///
/// 混入引擎 Mixin 后自动获得：
/// - CrudMixin: getById, getAll, watchAll, upsert, replaceEntry, hardDeleteById
/// - SoftDeleteMixin: softDelete, selectActive, getAllActive, watchAllActive
/// - SyncMixin: getUnsynced, markSynced, markAllSynced
@DriftAccessor(tables: [VocabularyEntries])
class VocabularyDao extends DatabaseAccessor<AppDatabase>
    with
        _$VocabularyDaoMixin,
        CrudMixin<VocabularyEntries, VocabularyEntry>,
        SoftDeleteMixin<VocabularyEntries, VocabularyEntry>,
        SyncMixin<VocabularyEntries, VocabularyEntry> {
  VocabularyDao(super.db);

  // ==================== 引擎接线 ====================

  @override
  TableInfo<VocabularyEntries, VocabularyEntry> get tableRef =>
      vocabularyEntries;

  @override
  Column<String> Function(VocabularyEntries tbl) get idColumn =>
      (t) => t.id;

  @override
  Column<DateTime> Function(VocabularyEntries tbl) get updatedAtColumn =>
      (t) => t.updatedAt;

  @override
  Column<DateTime> Function(VocabularyEntries tbl) get deletedAtColumn =>
      (t) => t.deletedAt;

  @override
  Column<bool> Function(VocabularyEntries tbl) get needsSyncColumn =>
      (t) => t.needsSync;

  // ==================== 业务专属查询 ====================

  /// 按书籍 ID 查询未删除的生词，按创建时间倒序
  Future<List<VocabularyEntry>> getVocabularyByBookId(String bookId) {
    return (selectActive()
          ..where((v) => v.bookId.equals(bookId))
          ..orderBy([(v) => OrderingTerm.desc(v.createdAt)]))
        .get();
  }

  /// 监听指定书籍的生词列表变化
  Stream<List<VocabularyEntry>> watchVocabularyByBookId(String bookId) {
    return (selectActive()
          ..where((v) => v.bookId.equals(bookId))
          ..orderBy([(v) => OrderingTerm.desc(v.createdAt)]))
        .watch();
  }

  /// 监听全局生词本（所有书籍），按创建时间倒序
  Stream<List<VocabularyEntry>> watchAllVocabulary() {
    return (selectActive()..orderBy([(v) => OrderingTerm.desc(v.createdAt)]))
        .watch();
  }

  /// 获取需要复习的生词（nextReviewAt <= 当前时间）
  Future<List<VocabularyEntry>> getWordsForReview() {
    final now = DateTime.now();
    return (selectActive()
          ..where((v) => v.nextReviewAt.isSmallerOrEqualValue(now))
          ..orderBy([(v) => OrderingTerm.asc(v.nextReviewAt)]))
        .get();
  }

  /// 更新生词掌握度和复习信息
  Future<void> updateMastery(
    String id,
    String masteryLevel,
    int reviewCount,
    DateTime? nextReviewAt,
  ) {
    return (update(vocabularyEntries)..where((v) => v.id.equals(id))).write(
      VocabularyEntriesCompanion(
        masteryLevel: Value(masteryLevel),
        reviewCount: Value(reviewCount),
        nextReviewAt: Value(nextReviewAt),
        updatedAt: Value(DateTime.now()),
        needsSync: const Value(true),
      ),
    );
  }
}
