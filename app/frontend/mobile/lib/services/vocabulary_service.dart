/// 生词本服务
///
/// 封装生词本的业务逻辑。
/// 提供生词收藏、间隔复习和掌握度管理。
library;

import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

import '../database/daos/vocabulary_dao.dart';
import '../database/database.dart';

/// UUID 生成器
const _uuid = Uuid();

/// 掌握程度常量
class MasteryLevel {
  const MasteryLevel._();

  static const String newWord = 'new';
  static const String learning = 'learning';
  static const String familiar = 'familiar';
  static const String mastered = 'mastered';
}

/// 生词本服务 — 本地业务操作
class VocabularyService {
  VocabularyService({required VocabularyDao vocabularyDao})
    : _vocabularyDao = vocabularyDao;

  final VocabularyDao _vocabularyDao;

  /// 保存生词
  Future<void> saveWord(
    String bookId,
    String word, {
    String? contextSentence,
    int? chapterIndex,
    double? position,
  }) {
    final now = DateTime.now();
    return _vocabularyDao.upsert(
      VocabularyEntriesCompanion.insert(
        id: _uuid.v4(),
        bookId: bookId,
        word: word,
        contextSentence: Value(contextSentence),
        chapterIndex: Value(chapterIndex),
        position: Value(position),
        createdAt: now,
        updatedAt: now,
      ),
    );
  }

  /// 记录复习结果，更新掌握度和下次复习时间
  ///
  /// 使用简化的间隔重复算法：
  /// - 记住：复习次数+1，间隔翻倍（1天→2天→4天→8天...）
  /// - 忘记：复习次数归零，间隔重置为 1 天
  Future<void> recordReview(String id, bool remembered) async {
    final entry = await _vocabularyDao.getById(id);
    if (entry == null) return;

    final int newReviewCount;
    final String newMastery;
    final DateTime nextReview;
    final now = DateTime.now();

    if (remembered) {
      newReviewCount = entry.reviewCount + 1;
      // 根据复习次数提升掌握度
      if (newReviewCount >= 5) {
        newMastery = MasteryLevel.mastered;
      } else if (newReviewCount >= 3) {
        newMastery = MasteryLevel.familiar;
      } else {
        newMastery = MasteryLevel.learning;
      }
      // 间隔翻倍：1天、2天、4天、8天...
      final intervalDays = 1 << newReviewCount; // 2^n
      nextReview = now.add(Duration(days: intervalDays));
    } else {
      newReviewCount = 0;
      newMastery = MasteryLevel.newWord;
      nextReview = now.add(const Duration(days: 1));
    }

    await _vocabularyDao.updateMastery(
      id,
      newMastery,
      newReviewCount,
      nextReview,
    );
  }

  /// 获取待复习的生词队列
  Future<List<VocabularyEntry>> getReviewQueue() {
    return _vocabularyDao.getWordsForReview();
  }

  /// 删除生词（软删除）
  Future<void> deleteWord(String id) {
    return _vocabularyDao.softDelete(id);
  }
}
