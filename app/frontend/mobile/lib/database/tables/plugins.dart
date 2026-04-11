/// 书源插件表定义
///
/// 存储用户安装的书源插件信息和配置。
/// 本地优先存储，联网时同步到云端备份。
library;

import 'package:drift/drift.dart';

import '../engine/table_interfaces.dart';

/// 插件表 — 存储书源插件注册信息
///
/// 字段说明：
/// - id: UUID 字符串主键
/// - name: 插件名称
/// - version: 插件版本号
/// - description: 插件描述（可选）
/// - author: 插件作者（可选）
/// - sourceUrl: 插件来源 URL（可选）
/// - config: 插件配置（JSON 字符串，可选）
/// - isEnabled: 是否启用
/// - installedAt: 安装时间
/// - createdAt: 创建时间
/// - updatedAt: 更新时间
/// - deletedAt: 软删除时间（null 表示未删除）
/// - needsSync: 是否需要同步到云端
@DataClassName('PluginEntry')
class Plugins extends Table
    implements HasId, HasTimestamps, SoftDeletable, Syncable {
  /// UUID 字符串主键
  TextColumn get id => text()();

  /// 插件名称
  TextColumn get name => text()();

  /// 插件版本号
  TextColumn get version => text()();

  /// 插件描述
  TextColumn get description => text().nullable()();

  /// 插件作者
  TextColumn get author => text().nullable()();

  /// 插件来源 URL
  TextColumn get sourceUrl => text().nullable()();

  /// 插件配置（JSON 字符串）
  TextColumn get config => text().nullable()();

  /// 是否启用
  BoolColumn get isEnabled => boolean().withDefault(const Constant(true))();

  /// 安装时间
  DateTimeColumn get installedAt => dateTime()();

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
