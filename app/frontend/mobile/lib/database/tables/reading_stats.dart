/// 阅读统计表定义
///
/// 记录每本书的阅读统计数据，包括阅读次数、速度和完成率。
/// 本地优先存储，联网时同步到云端备份。
library;

import 'package:drift/drift.dart';

import '../engine/table_interfaces.dart';

/// 阅读统计表 — 存储阅读行为数据
///
/// 字段说明：
/// - id: UUID 字符串主键
/// - bookId: 关联书籍 ID
/// - sessionsCount: 阅读次数（会话数）
/// - averageSpeed: 平均阅读速度（字/分）
/// - completionRate: 完成率（0.0 ~ 1.0）
/// - startedAt: 首次阅读时间（可选）
/// - completedAt: 读完时间（可选）
/// - createdAt: 创建时间
/// - updatedAt: 更新时间
/// - deletedAt: 软删除时间（null 表示未删除）
/// - needsSync: 是否需要同步到云端
@DataClassName('ReadingStatsEntry')
class ReadingStatsEntries extends Table
    implements HasId, HasTimestamps, SoftDeletable, Syncable {
  /// UUID 字符串主键
  TextColumn get id => text()();

  /// 关联书籍 ID
  TextColumn get bookId => text()();

  /// 阅读次数（会话数）
  IntColumn get sessionsCount => integer().withDefault(const Constant(0))();

  /// 平均阅读速度（字/分）
  IntColumn get averageSpeed => integer().withDefault(const Constant(0))();

  /// 完成率（0.0 ~ 1.0）
  RealColumn get completionRate => real().withDefault(const Constant(0.0))();

  /// 首次阅读时间
  DateTimeColumn get startedAt => dateTime().nullable()();

  /// 读完时间
  DateTimeColumn get completedAt => dateTime().nullable()();

  /// 软删除时间（null 表示未删除）
  DateTimeColumn get deletedAt => dateTime().nullable()();

  /// 创建时间
  DateTimeColumn get createdAt => dateTime()();

  /// 更新时间
  DateTimeColumn get updatedAt => dateTime()();

  /// 是否需要同步到云端
  BoolColumn get needsSync => boolean().withDefault(const Constant(true))();

  @override
  Set<Column> get primaryKey => {id};
}
