/// 阅读服务
///
/// 封装阅读进度和书签的业务逻辑。
/// 提供位置更新、阅读会话结束、书签切换等操作。
library;

import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

import '../database/daos/bookmark_dao.dart';
import '../database/daos/reading_progress_dao.dart';
import '../database/database.dart';

/// UUID 生成器
const _uuid = Uuid();

/// 阅读服务 — 本地业务操作
///
/// 组合 ReadingProgressDao 和 BookmarkDao 完成阅读相关操作。
class ReadingService {
  ReadingService({
    required ReadingProgressDao readingProgressDao,
    required BookmarkDao bookmarkDao,
  }) : _readingProgressDao = readingProgressDao,
       _bookmarkDao = bookmarkDao;

  final ReadingProgressDao _readingProgressDao;
  final BookmarkDao _bookmarkDao;

  /// 更新阅读位置（高频操作）
  Future<void> updatePosition(String bookId, int chapter, double position) {
    return _readingProgressDao.updatePosition(bookId, chapter, position);
  }

  /// 结束阅读会话：累加阅读时长
  Future<void> endSession(String bookId, int readingSeconds) {
    return _readingProgressDao.addReadingTime(bookId, readingSeconds);
  }

  /// 切换书签（已存在则删除，不存在则创建）
  ///
  /// 返回 true 表示新增书签，false 表示已移除书签。
  Future<bool> toggleBookmark(
    String bookId,
    int? chapterIndex,
    double position, {
    String? title,
  }) async {
    // 查找已有书签
    final bookmarks = await _bookmarkDao.getBookmarksByBookId(bookId);
    final existing = bookmarks.where((b) {
      if (chapterIndex != null && b.chapterIndex != chapterIndex) return false;
      return (b.position - position).abs() < 0.001;
    }).toList();

    if (existing.isNotEmpty) {
      // 已存在 → 软删除
      await _bookmarkDao.softDelete(existing.first.id);
      return false;
    }

    // 不存在 → 创建
    final now = DateTime.now();
    await _bookmarkDao.upsert(
      BookmarksCompanion.insert(
        id: _uuid.v4(),
        bookId: bookId,
        chapterIndex: Value(chapterIndex),
        position: position,
        title: Value(title),
        createdAt: now,
        updatedAt: now,
      ),
    );
    return true;
  }

  /// 获取"继续阅读"列表（按最后阅读时间倒序）
  Future<List<ReadingProgressEntry>> getContinueReadingList() {
    return _readingProgressDao.getAllActiveProgress();
  }
}
