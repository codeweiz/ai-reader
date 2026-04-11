/// 创作表定义
///
/// 存储用户的创作草稿和已发布内容。
/// 本地优先存储，联网时同步到云端备份。
library;

import 'package:drift/drift.dart';

import '../engine/table_interfaces.dart';

/// 创作表 — 存储创作内容
///
/// 字段说明：
/// - id: UUID 字符串主键
/// - title: 创作标题
/// - content: 创作正文（可选，初始可为空）
/// - status: 状态 — draft / editing / published
/// - platform: 目标平台（可选，如"公众号"、"知乎"）
/// - wordCount: 字数统计
/// - createdAt: 创建时间
/// - updatedAt: 更新时间
/// - deletedAt: 软删除时间（null 表示未删除）
/// - needsSync: 是否需要同步到云端
@DataClassName('CreationEntry')
class Creations extends Table
    implements HasId, HasTimestamps, SoftDeletable, Syncable {
  /// UUID 字符串主键
  TextColumn get id => text()();

  /// 创作标题
  TextColumn get title => text()();

  /// 创作正文
  TextColumn get content => text().nullable()();

  /// 状态：draft / editing / published
  TextColumn get status => text().withDefault(const Constant('draft'))();

  /// 目标平台（如"公众号"、"知乎"）
  TextColumn get platform => text().nullable()();

  /// 字数统计
  IntColumn get wordCount => integer().withDefault(const Constant(0))();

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
