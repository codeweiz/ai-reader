/// 阅读位置编解码工具
///
/// 将章节索引 + 章节内滚动百分比编码为一个 0~1 的 double 值，
/// 存入 `currentPosition` 字段；反向解码时还原出章节索引和章节内位置。
///
/// 编码公式：position = (chapterIndex + scrollFraction) / totalChapters
/// 解码公式：chapterIndex = (position * totalChapters).floor()
///           scrollFraction = position * totalChapters - chapterIndex
library;

/// 阅读位置编解码结果
class DecodedPosition {
  const DecodedPosition({
    required this.chapterIndex,
    required this.scrollFraction,
  });

  /// 章节索引（从 0 开始）
  final int chapterIndex;

  /// 章节内滚动百分比（0.0 ~ 1.0）
  final double scrollFraction;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is DecodedPosition &&
          runtimeType == other.runtimeType &&
          chapterIndex == other.chapterIndex &&
          scrollFraction == other.scrollFraction;

  @override
  int get hashCode => Object.hash(chapterIndex, scrollFraction);

  @override
  String toString() =>
      'DecodedPosition(chapter: $chapterIndex, scroll: $scrollFraction)';
}

/// 将章节索引和章节内滚动百分比编码为 0~1 的 position 值
///
/// [chapterIndex] 当前章节索引（从 0 开始）
/// [scrollFraction] 章节内滚动百分比（0.0 ~ 1.0）
/// [totalChapters] 总章节数（必须 > 0）
///
/// 返回值范围：0.0 ~ 1.0
double encodeReadingPosition({
  required int chapterIndex,
  required double scrollFraction,
  required int totalChapters,
}) {
  if (totalChapters <= 0) return 0.0;

  final safeChapter = chapterIndex.clamp(0, totalChapters - 1);
  final safeFraction = scrollFraction.clamp(0.0, 1.0);

  final position = (safeChapter + safeFraction) / totalChapters;
  return position.clamp(0.0, 1.0);
}

/// 从 0~1 的 position 值解码出章节索引和章节内滚动百分比
///
/// [position] 编码后的位置值（0.0 ~ 1.0）
/// [totalChapters] 总章节数（必须 > 0）
///
/// 返回 [DecodedPosition]，包含 chapterIndex 和 scrollFraction
DecodedPosition decodeReadingPosition({
  required double position,
  required int totalChapters,
}) {
  if (totalChapters <= 0) {
    return const DecodedPosition(chapterIndex: 0, scrollFraction: 0.0);
  }

  final safePosition = position.clamp(0.0, 1.0);
  final scaled = safePosition * totalChapters;
  // 最后一章的末尾: scaled == totalChapters，此时 chapter 应为最后一章
  final chapterIndex = scaled.floor().clamp(0, totalChapters - 1);
  final scrollFraction = (scaled - chapterIndex).clamp(0.0, 1.0);

  return DecodedPosition(
    chapterIndex: chapterIndex,
    scrollFraction: scrollFraction,
  );
}
