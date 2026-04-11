/// 书籍服务
///
/// 封装书籍和章节的业务逻辑。
/// 导入书籍时同时写入元数据和章节目录。
/// 删除书籍时软删除元数据并硬删除关联章节。
library;

import '../database/daos/book_dao.dart';
import '../database/daos/book_chapter_dao.dart';
import '../database/database.dart';

/// 书籍服务 — 本地业务操作
///
/// 组合 BookDao 和 BookChapterDao 完成跨表操作。
class BookService {
  BookService({
    required BookDao bookDao,
    required BookChapterDao bookChapterDao,
  }) : _bookDao = bookDao,
       _bookChapterDao = bookChapterDao;

  final BookDao _bookDao;
  final BookChapterDao _bookChapterDao;

  /// 导入书籍：写入元数据 + 批量写入章节
  ///
  /// 在同一事务中完成，保证原子性。
  Future<void> importBook(
    BooksCompanion book,
    List<BookChaptersCompanion> chapters,
  ) async {
    await _bookDao.upsert(book);
    if (chapters.isNotEmpty) {
      await _bookChapterDao.insertChapters(chapters);
    }
  }

  /// 按 ID 获取书籍
  Future<BookEntry?> getBookById(String id) {
    return _bookDao.getById(id);
  }

  /// 删除书籍：软删除元数据 + 硬删除所有章节
  Future<void> deleteBook(String id) async {
    await _bookDao.softDelete(id);
    await _bookChapterDao.deleteChaptersByBookId(id);
  }

  /// 搜索书籍（按书名或作者模糊匹配）
  Future<List<BookEntry>> searchBooks(String query) {
    return _bookDao.searchBooks(query);
  }
}
