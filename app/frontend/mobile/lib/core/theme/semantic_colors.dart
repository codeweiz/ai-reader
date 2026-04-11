/// 语义色扩展
///
/// 基于 M3 ColorScheme，扩展阅读专属语义色。
/// 标注、笔记、AI、进度等使用统一的语义色定义，确保三套主题一致性。
library;

import 'package:flutter/material.dart';

/// 应用语义色 — 阅读器专属的功能性色彩
///
/// 通过 ThemeExtension 注入到 ThemeData 中，在 Widget 中通过
/// `Theme.of(context).extension<AppSemanticColors>()` 获取。
class AppSemanticColors extends ThemeExtension<AppSemanticColors> {
  const AppSemanticColors({
    required this.highlight,
    required this.noteIndicator,
    required this.aiAccent,
    required this.progressTrack,
    required this.vocabularyMark,
    required this.linkColor,
  });

  /// 用户标注高亮色（半透明叠加在原文上）
  final Color highlight;

  /// 笔记标记色
  final Color noteIndicator;

  /// AI 对话/发现强调色
  final Color aiAccent;

  /// 阅读进度条色
  final Color progressTrack;

  /// 生词标记色
  final Color vocabularyMark;

  /// 知识关联色
  final Color linkColor;

  /// 浅色语义色
  factory AppSemanticColors.light() {
    return const AppSemanticColors(
      highlight: Color(0x66FFB74D), // amber 半透明
      noteIndicator: Color(0xFF81C784), // sage green
      aiAccent: Color(0xFFC8956C), // 主色调暖棕
      progressTrack: Color(0xFFC8956C),
      vocabularyMark: Color(0xFF64B5F6), // 柔和蓝
      linkColor: Color(0xFF9575CD), // 紫色（三级色）
    );
  }

  /// 深色语义色
  factory AppSemanticColors.dark() {
    return const AppSemanticColors(
      highlight: Color(0x55FFB74D),
      noteIndicator: Color(0xFF66BB6A),
      aiAccent: Color(0xFFD4A574),
      progressTrack: Color(0xFFD4A574),
      vocabularyMark: Color(0xFF42A5F5),
      linkColor: Color(0xFFB39DDB),
    );
  }

  /// 墨水屏语义色（纯灰度）
  factory AppSemanticColors.eink() {
    return const AppSemanticColors(
      highlight: Color(0x33000000), // 灰色半透明
      noteIndicator: Color(0xFF616161),
      aiAccent: Colors.black,
      progressTrack: Colors.black,
      vocabularyMark: Color(0xFF757575),
      linkColor: Color(0xFF424242),
    );
  }

  @override
  AppSemanticColors copyWith({
    Color? highlight,
    Color? noteIndicator,
    Color? aiAccent,
    Color? progressTrack,
    Color? vocabularyMark,
    Color? linkColor,
  }) {
    return AppSemanticColors(
      highlight: highlight ?? this.highlight,
      noteIndicator: noteIndicator ?? this.noteIndicator,
      aiAccent: aiAccent ?? this.aiAccent,
      progressTrack: progressTrack ?? this.progressTrack,
      vocabularyMark: vocabularyMark ?? this.vocabularyMark,
      linkColor: linkColor ?? this.linkColor,
    );
  }

  @override
  AppSemanticColors lerp(
    covariant ThemeExtension<AppSemanticColors>? other,
    double t,
  ) {
    if (other is! AppSemanticColors) return this;
    return AppSemanticColors(
      highlight: Color.lerp(highlight, other.highlight, t)!,
      noteIndicator: Color.lerp(noteIndicator, other.noteIndicator, t)!,
      aiAccent: Color.lerp(aiAccent, other.aiAccent, t)!,
      progressTrack: Color.lerp(progressTrack, other.progressTrack, t)!,
      vocabularyMark: Color.lerp(vocabularyMark, other.vocabularyMark, t)!,
      linkColor: Color.lerp(linkColor, other.linkColor, t)!,
    );
  }
}
