/// 阅读进度表定义
///
/// 记录每本书的阅读进度，包括当前章节、位置百分比和累计阅读时长。
/// 本地优先存储，后台异步同步到云端。
library;

import 'package:drift/drift.dart';

import '../engine/table_interfaces.dart';

/// 阅读进度表
///
/// 字段说明：
/// - id: UUID 字符串主键
/// - bookId: 关联书籍 ID
/// - currentChapter: 当前章节索引
/// - currentPosition: 当前位置（0.0 ~ 1.0 百分比）
/// - totalReadingSeconds: 累计阅读秒数
/// - lastReadAt: 最后阅读时间
/// - createdAt: 创建时间
/// - updatedAt: 更新时间
/// - deletedAt: 软删除时间（null 表示未删除）
/// - needsSync: 是否需要同步
@DataClassName('ReadingProgressEntry')
class ReadingProgressEntries extends Table
    implements HasId, HasTimestamps, SoftDeletable, Syncable {
  /// UUID 字符串主键
  TextColumn get id => text()();

  /// 关联书籍 ID
  TextColumn get bookId => text()();

  /// 当前章节索引
  IntColumn get currentChapter => integer().withDefault(const Constant(0))();

  /// 当前位置百分比（0.0 ~ 1.0）
  RealColumn get currentPosition => real().withDefault(const Constant(0.0))();

  /// 累计阅读秒数
  IntColumn get totalReadingSeconds =>
      integer().withDefault(const Constant(0))();

  /// 最后阅读时间
  DateTimeColumn get lastReadAt => dateTime()();

  /// 创建时间
  DateTimeColumn get createdAt => dateTime()();

  /// 更新时间
  DateTimeColumn get updatedAt => dateTime()();

  /// 软删除时间（null 表示未删除）
  DateTimeColumn get deletedAt => dateTime().nullable()();

  /// 是否需要同步
  BoolColumn get needsSync => boolean().withDefault(const Constant(true))();

  @override
  Set<Column> get primaryKey => {id};
}
