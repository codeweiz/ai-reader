/// 笔记/标注表定义
///
/// 记录用户的笔记、高亮标注和书签。
/// 本地优先存储，联网时双向同步，冲突时保留双版本。
library;

import 'package:drift/drift.dart';

import '../engine/table_interfaces.dart';

/// 笔记表
///
/// 字段说明：
/// - id: UUID 字符串主键
/// - bookId: 关联书籍 ID
/// - chapterIndex: 章节索引（可选）
/// - content: 笔记内容
/// - highlight: 标注的原文（可选）
/// - positionStart: 起始位置（可选）
/// - positionEnd: 结束位置（可选）
/// - noteType: 类型 — highlight / note / bookmark
/// - color: 标注颜色（可选）
/// - createdAt: 创建时间
/// - updatedAt: 更新时间
/// - deletedAt: 软删除时间（null 表示未删除）
/// - needsSync: 是否需要同步
@DataClassName('NoteEntry')
class Notes extends Table
    implements HasId, HasTimestamps, SoftDeletable, Syncable {
  /// UUID 字符串主键
  TextColumn get id => text()();

  /// 关联书籍 ID
  TextColumn get bookId => text()();

  /// 章节索引
  IntColumn get chapterIndex => integer().nullable()();

  /// 笔记内容
  TextColumn get content => text()();

  /// 标注的原文
  TextColumn get highlight => text().nullable()();

  /// 起始位置（百分比）
  RealColumn get positionStart => real().nullable()();

  /// 结束位置（百分比）
  RealColumn get positionEnd => real().nullable()();

  /// 笔记类型：highlight / note / bookmark
  TextColumn get noteType => text()();

  /// 标注颜色
  TextColumn get color => text().nullable()();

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
