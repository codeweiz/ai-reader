/// 书籍数据访问对象
///
/// 封装书籍表的本地 CRUD 操作。
/// Service 层通过 BookDao 与本地数据库交互。
library;

import 'package:drift/drift.dart';

import '../database.dart';
import '../tables/books.dart';

part 'book_dao.g.dart';

/// 书籍 DAO — 本地数据库操作
///
/// 提供书籍的增删改查和同步状态查询。
/// 所有方法直接操作 Drift 生成的表类型。
@DriftAccessor(tables: [Books])
class BookDao extends DatabaseAccessor<AppDatabase> with _$BookDaoMixin {
  BookDao(super.db);

  /// 查询所有书籍，按更新时间倒序
  Future<List<BookEntry>> getAllBooks() {
    return (select(
      books,
    )..orderBy([(b) => OrderingTerm.desc(b.updatedAt)])).get();
  }

  /// 监听所有书籍变化（实时更新）
  Stream<List<BookEntry>> watchAllBooks() {
    return (select(
      books,
    )..orderBy([(b) => OrderingTerm.desc(b.updatedAt)])).watch();
  }

  /// 按 ID 查询单本书籍
  Future<BookEntry?> getBookById(String id) {
    return (select(books)..where((b) => b.id.equals(id))).getSingleOrNull();
  }

  /// 插入书籍（冲突时更新）
  Future<void> insertBook(BooksCompanion entry) {
    return into(books).insertOnConflictUpdate(entry);
  }

  /// 更新书籍
  Future<bool> updateBook(BookEntry entry) {
    return update(books).replace(entry);
  }

  /// 删除书籍
  Future<int> deleteBook(String id) {
    return (delete(books)..where((b) => b.id.equals(id))).go();
  }

  /// 查询需要同步的书籍
  Future<List<BookEntry>> getUnsyncedBooks() {
    return (select(books)..where((b) => b.needsSync.equals(true))).get();
  }

  /// 按分类查询书籍
  Future<List<BookEntry>> getBooksByCategory(String category) {
    return (select(books)..where((b) => b.category.equals(category))).get();
  }

  /// 搜索书籍（按书名或作者模糊匹配）
  Future<List<BookEntry>> searchBooks(String query) {
    final pattern = '%$query%';
    return (select(
      books,
    )..where((b) => b.title.like(pattern) | b.author.like(pattern))).get();
  }
}
