/// 生词本表定义
///
/// 记录用户在阅读中收藏的生词，支持间隔复习。
/// 本地优先存储，联网时双向同步。
library;

import 'package:drift/drift.dart';

import '../engine/table_interfaces.dart';

/// 生词本表 — 存储用户收藏的生词
///
/// 字段说明：
/// - id: UUID 字符串主键
/// - bookId: 关联书籍 ID（生词来源）
/// - word: 生词原文
/// - contextSentence: 原文上下文（可选）
/// - chapterIndex: 所在章节索引（可选）
/// - position: 所在位置百分比（可选）
/// - definition: 释义（可选，可由 AI 填充）
/// - phonetic: 音标（可选）
/// - partOfSpeech: 词性（可选）
/// - masteryLevel: 掌握程度 — new / learning / familiar / mastered
/// - reviewCount: 复习次数
/// - nextReviewAt: 下次复习时间（间隔复习算法）
/// - createdAt: 创建时间
/// - updatedAt: 更新时间
/// - deletedAt: 软删除时间（null 表示未删除）
/// - needsSync: 是否需要同步到云端
@DataClassName('VocabularyEntry')
class VocabularyEntries extends Table
    implements HasId, HasTimestamps, SoftDeletable, Syncable {
  /// UUID 字符串主键
  TextColumn get id => text()();

  /// 关联书籍 ID（生词来源）
  TextColumn get bookId => text()();

  /// 生词原文
  TextColumn get word => text()();

  /// 原文上下文
  TextColumn get contextSentence => text().nullable()();

  /// 所在章节索引
  IntColumn get chapterIndex => integer().nullable()();

  /// 所在位置百分比
  RealColumn get position => real().nullable()();

  /// 释义（可由 AI 填充）
  TextColumn get definition => text().nullable()();

  /// 音标
  TextColumn get phonetic => text().nullable()();

  /// 词性
  TextColumn get partOfSpeech => text().nullable()();

  /// 掌握程度：new / learning / familiar / mastered
  TextColumn get masteryLevel => text().withDefault(const Constant('new'))();

  /// 复习次数
  IntColumn get reviewCount => integer().withDefault(const Constant(0))();

  /// 下次复习时间（间隔复习算法）
  DateTimeColumn get nextReviewAt => dateTime().nullable()();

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
