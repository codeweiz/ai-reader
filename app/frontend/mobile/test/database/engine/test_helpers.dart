/// 引擎测试辅助工具
///
/// 提供内存测试数据库和各表的 Companion 工厂函数。
/// 所有测试通过这些工厂函数创建测试数据，保持一致性。
import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:ai_reader/database/database.dart';

/// 创建内存测试数据库
AppDatabase createTestDatabase() => AppDatabase(NativeDatabase.memory());

/// 测试用书籍 Companion 工厂
BooksCompanion testBook({
  String id = 'test-book-1',
  String title = '测试书籍',
  String? author = '测试作者',
  String format = 'epub',
  String filePath = '/test/book.epub',
  String? category,
  bool needsSync = true,
  DateTime? deletedAt,
  DateTime? createdAt,
  DateTime? updatedAt,
}) {
  final now = DateTime.now();
  return BooksCompanion.insert(
    id: id,
    title: title,
    author: Value(author),
    format: format,
    filePath: filePath,
    category: Value(category),
    needsSync: Value(needsSync),
    deletedAt: Value(deletedAt),
    createdAt: createdAt ?? now,
    updatedAt: updatedAt ?? now,
  );
}

/// 测试用书签 Companion 工厂
BookmarksCompanion testBookmark({
  String id = 'test-bookmark-1',
  String bookId = 'test-book-1',
  int? chapterIndex,
  double position = 0.5,
  String? title,
  String? color,
  bool needsSync = true,
  DateTime? deletedAt,
  DateTime? createdAt,
  DateTime? updatedAt,
}) {
  final now = DateTime.now();
  return BookmarksCompanion.insert(
    id: id,
    bookId: bookId,
    chapterIndex: Value(chapterIndex),
    position: position,
    title: Value(title),
    color: Value(color),
    needsSync: Value(needsSync),
    deletedAt: Value(deletedAt),
    createdAt: createdAt ?? now,
    updatedAt: updatedAt ?? now,
  );
}

/// 测试用笔记 Companion 工厂
NotesCompanion testNote({
  String id = 'test-note-1',
  String bookId = 'test-book-1',
  int? chapterIndex,
  String content = '测试笔记内容',
  String? highlight,
  String noteType = 'note',
  String? color,
  bool needsSync = true,
  DateTime? deletedAt,
  DateTime? createdAt,
  DateTime? updatedAt,
}) {
  final now = DateTime.now();
  return NotesCompanion.insert(
    id: id,
    bookId: bookId,
    chapterIndex: Value(chapterIndex),
    content: content,
    highlight: Value(highlight),
    noteType: noteType,
    color: Value(color),
    needsSync: Value(needsSync),
    deletedAt: Value(deletedAt),
    createdAt: createdAt ?? now,
    updatedAt: updatedAt ?? now,
  );
}

/// 测试用阅读进度 Companion 工厂
ReadingProgressEntriesCompanion testReadingProgress({
  String id = 'test-progress-1',
  String bookId = 'test-book-1',
  int currentChapter = 0,
  double currentPosition = 0.0,
  int totalReadingSeconds = 0,
  bool needsSync = true,
  DateTime? deletedAt,
  DateTime? lastReadAt,
  DateTime? createdAt,
  DateTime? updatedAt,
}) {
  final now = DateTime.now();
  return ReadingProgressEntriesCompanion.insert(
    id: id,
    bookId: bookId,
    currentChapter: Value(currentChapter),
    currentPosition: Value(currentPosition),
    totalReadingSeconds: Value(totalReadingSeconds),
    needsSync: Value(needsSync),
    deletedAt: Value(deletedAt),
    lastReadAt: lastReadAt ?? now,
    createdAt: createdAt ?? now,
    updatedAt: updatedAt ?? now,
  );
}

/// 测试用阅读统计 Companion 工厂
ReadingStatsEntriesCompanion testReadingStats({
  String id = 'test-stats-1',
  String bookId = 'test-book-1',
  int sessionsCount = 0,
  int averageSpeed = 0,
  double completionRate = 0.0,
  bool needsSync = true,
  DateTime? deletedAt,
  DateTime? createdAt,
  DateTime? updatedAt,
}) {
  final now = DateTime.now();
  return ReadingStatsEntriesCompanion.insert(
    id: id,
    bookId: bookId,
    sessionsCount: Value(sessionsCount),
    averageSpeed: Value(averageSpeed),
    completionRate: Value(completionRate),
    needsSync: Value(needsSync),
    deletedAt: Value(deletedAt),
    createdAt: createdAt ?? now,
    updatedAt: updatedAt ?? now,
  );
}

/// 测试用生词 Companion 工厂
VocabularyEntriesCompanion testVocabulary({
  String id = 'test-vocab-1',
  String bookId = 'test-book-1',
  String word = 'ephemeral',
  String? contextSentence,
  String? definition,
  String? phonetic,
  String? partOfSpeech,
  bool needsSync = true,
  DateTime? deletedAt,
  DateTime? createdAt,
  DateTime? updatedAt,
}) {
  final now = DateTime.now();
  return VocabularyEntriesCompanion.insert(
    id: id,
    bookId: bookId,
    word: word,
    contextSentence: Value(contextSentence),
    definition: Value(definition),
    phonetic: Value(phonetic),
    partOfSpeech: Value(partOfSpeech),
    needsSync: Value(needsSync),
    deletedAt: Value(deletedAt),
    createdAt: createdAt ?? now,
    updatedAt: updatedAt ?? now,
  );
}

/// 测试用章节 Companion 工厂
BookChaptersCompanion testBookChapter({
  String id = 'test-chapter-1',
  String bookId = 'test-book-1',
  String? parentId,
  int chapterIndex = 0,
  int depth = 0,
  String title = '第一章',
  int wordCount = 0,
  String? contentRef,
  bool needsSync = true,
  DateTime? createdAt,
  DateTime? updatedAt,
}) {
  final now = DateTime.now();
  return BookChaptersCompanion.insert(
    id: id,
    bookId: bookId,
    parentId: Value(parentId),
    chapterIndex: chapterIndex,
    depth: Value(depth),
    title: title,
    wordCount: Value(wordCount),
    contentRef: Value(contentRef),
    needsSync: Value(needsSync),
    createdAt: createdAt ?? now,
    updatedAt: updatedAt ?? now,
  );
}

/// 测试用插件 Companion 工厂
PluginsCompanion testPlugin({
  String id = 'test-plugin-1',
  String name = '测试插件',
  String version = '1.0.0',
  String? description,
  String? author,
  String? sourceUrl,
  String? config,
  bool isEnabled = true,
  bool needsSync = true,
  DateTime? deletedAt,
  DateTime? installedAt,
  DateTime? createdAt,
  DateTime? updatedAt,
}) {
  final now = DateTime.now();
  return PluginsCompanion.insert(
    id: id,
    name: name,
    version: version,
    description: Value(description),
    author: Value(author),
    sourceUrl: Value(sourceUrl),
    config: Value(config),
    isEnabled: Value(isEnabled),
    needsSync: Value(needsSync),
    deletedAt: Value(deletedAt),
    installedAt: installedAt ?? now,
    createdAt: createdAt ?? now,
    updatedAt: updatedAt ?? now,
  );
}

/// 测试用创作 Companion 工厂
CreationsCompanion testCreation({
  String id = 'test-creation-1',
  String title = '测试创作',
  String? content,
  String status = 'draft',
  String? platform,
  int wordCount = 0,
  bool needsSync = true,
  DateTime? deletedAt,
  DateTime? createdAt,
  DateTime? updatedAt,
}) {
  final now = DateTime.now();
  return CreationsCompanion.insert(
    id: id,
    title: title,
    content: Value(content),
    status: Value(status),
    platform: Value(platform),
    wordCount: Value(wordCount),
    needsSync: Value(needsSync),
    deletedAt: Value(deletedAt),
    createdAt: createdAt ?? now,
    updatedAt: updatedAt ?? now,
  );
}
