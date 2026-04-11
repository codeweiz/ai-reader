/// 书籍表定义
///
/// 本地数据库中书籍元数据的 Drift 表定义。
/// 书籍数据以本地为主存储，联网时同步到云端备份。
library;

import 'package:drift/drift.dart';

import '../engine/table_interfaces.dart';

/// 书籍表 — 存储书籍元数据
///
/// 字段说明：
/// - id: UUID 字符串主键
/// - title: 书名（必填）
/// - author: 作者（可选）
/// - coverUrl: 封面图 URL 或本地路径（可选）
/// - format: 文件格式（epub/pdf/txt/mobi）
/// - language: 语言（可选）
/// - category: 分类（可选）
/// - totalChapters: 总章节数
/// - filePath: 本地文件路径
/// - fileSize: 文件大小（字节）
/// - description: 书籍简介（可选）
/// - publisher: 出版社（可选）
/// - isbn: ISBN（可选）
/// - publishedDate: 出版日期（可选）
/// - aiIndexStatus: AI 向量化索引状态
/// - createdAt: 导入时间
/// - updatedAt: 最后更新时间
/// - deletedAt: 软删除时间（null 表示未删除）
/// - needsSync: 是否需要同步到云端
@DataClassName('BookEntry')
class Books extends Table
    implements HasId, HasTimestamps, SoftDeletable, Syncable {
  /// UUID 字符串主键
  TextColumn get id => text()();

  /// 书名
  TextColumn get title => text()();

  /// 作者
  TextColumn get author => text().nullable()();

  /// 封面图 URL 或本地路径
  TextColumn get coverUrl => text().nullable()();

  /// 文件格式：epub / pdf / txt / mobi
  TextColumn get format => text()();

  /// 语言代码（如 zh, en）
  TextColumn get language => text().nullable()();

  /// 分类
  TextColumn get category => text().nullable()();

  /// 总章节数
  IntColumn get totalChapters => integer().withDefault(const Constant(0))();

  /// 本地文件路径
  TextColumn get filePath => text()();

  /// 文件大小（字节）
  IntColumn get fileSize => integer().withDefault(const Constant(0))();

  /// 书籍简介
  TextColumn get description => text().nullable()();

  /// 出版社
  TextColumn get publisher => text().nullable()();

  /// ISBN
  TextColumn get isbn => text().nullable()();

  /// 出版日期
  TextColumn get publishedDate => text().nullable()();

  /// AI 向量化索引状态：pending / indexing / ready / failed
  TextColumn get aiIndexStatus =>
      text().withDefault(const Constant('pending'))();

  /// 导入时间
  DateTimeColumn get createdAt => dateTime()();

  /// 最后更新时间
  DateTimeColumn get updatedAt => dateTime()();

  /// 软删除时间（null 表示未删除）
  DateTimeColumn get deletedAt => dateTime().nullable()();

  /// 是否需要同步到云端
  BoolColumn get needsSync => boolean().withDefault(const Constant(true))();

  @override
  Set<Column> get primaryKey => {id};
}
