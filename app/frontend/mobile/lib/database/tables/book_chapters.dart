/// 书籍章节表定义
///
/// 存储书籍的章节目录结构，支持嵌套层级。
/// 本地优先存储，联网时同步到云端备份。
library;

import 'package:drift/drift.dart';

import '../engine/table_interfaces.dart';

/// 章节表 — 存储书籍章节目录
///
/// 字段说明：
/// - id: UUID 字符串主键
/// - bookId: 关联书籍 ID
/// - parentId: 父章节 ID（可选，支持嵌套目录）
/// - chapterIndex: 同层排序索引
/// - depth: 嵌套层级（0 为顶层）
/// - title: 章节标题
/// - wordCount: 章节字数
/// - contentRef: EPUB 内容引用路径（可选）
/// - createdAt: 创建时间
/// - updatedAt: 更新时间
/// - needsSync: 是否需要同步到云端
@DataClassName('BookChapterEntry')
class BookChapters extends Table implements HasId, HasTimestamps, Syncable {
  /// UUID 字符串主键
  TextColumn get id => text()();

  /// 关联书籍 ID
  TextColumn get bookId => text()();

  /// 父章节 ID（自引用，支持嵌套目录）
  TextColumn get parentId => text().nullable()();

  /// 同层排序索引
  IntColumn get chapterIndex => integer()();

  /// 嵌套层级（0 为顶层）
  IntColumn get depth => integer().withDefault(const Constant(0))();

  /// 章节标题
  TextColumn get title => text()();

  /// 章节字数
  IntColumn get wordCount => integer().withDefault(const Constant(0))();

  /// EPUB 内容引用路径
  TextColumn get contentRef => text().nullable()();

  /// 创建时间
  DateTimeColumn get createdAt => dateTime()();

  /// 更新时间
  DateTimeColumn get updatedAt => dateTime()();

  /// 是否需要同步到云端
  BoolColumn get needsSync => boolean().withDefault(const Constant(true))();

  @override
  Set<Column> get primaryKey => {id};
}
