/// 书签表定义
///
/// 记录用户在书籍中标记的书签位置。
/// 本地优先存储，联网时双向同步。
library;

import 'package:drift/drift.dart';

import '../engine/table_interfaces.dart';

/// 书签表 — 存储阅读书签
///
/// 字段说明：
/// - id: UUID 字符串主键
/// - bookId: 关联书籍 ID
/// - chapterIndex: 章节索引（可选）
/// - position: 位置百分比（0.0 ~ 1.0）
/// - title: 可选标签名（用户自定义）
/// - color: 书签颜色（可选）
/// - createdAt: 创建时间
/// - updatedAt: 更新时间
/// - deletedAt: 软删除时间（null 表示未删除）
/// - needsSync: 是否需要同步到云端
@DataClassName('BookmarkEntry')
class Bookmarks extends Table
    implements HasId, HasTimestamps, SoftDeletable, Syncable {
  /// UUID 字符串主键
  TextColumn get id => text()();

  /// 关联书籍 ID
  TextColumn get bookId => text()();

  /// 章节索引
  IntColumn get chapterIndex => integer().nullable()();

  /// 位置百分比（0.0 ~ 1.0）
  RealColumn get position => real()();

  /// 可选标签名（用户自定义）
  TextColumn get title => text().nullable()();

  /// 书签颜色
  TextColumn get color => text().nullable()();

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
