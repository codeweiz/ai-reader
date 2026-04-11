/// 阅读器 Provider
///
/// 管理阅读器的 UI 状态：当前章节索引、工具栏可见性、
/// 字体大小、行高、背景色等阅读偏好设置。
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// 当前章节索引（阅读器内翻页时更新）
final readerChapterIndexProvider = StateProvider<int>((ref) => 0);

/// 工具栏（顶栏 + 底栏）可见性
final readerBarsVisibleProvider = StateProvider<bool>((ref) => false);

/// 阅读器字体大小（sp）
final readerFontSizeProvider = StateProvider<double>((ref) => 18.0);

/// 阅读器行高倍数
final readerLineHeightProvider = StateProvider<double>((ref) => 1.8);

/// 阅读器背景色
final readerBgColorProvider = StateProvider<Color>(
  (ref) => const Color(0xFFF8F4EE),
);

/// 预定义的护眼背景色列表
const List<Color> kReaderBackgroundColors = [
  Color(0xFFFFFFFF), // 纯白
  Color(0xFFF8F4EE), // 暖白（默认）
  Color(0xFFF5F0E1), // 米黄
  Color(0xFFE8F0E8), // 浅绿
  Color(0xFF2C2C2C), // 深灰
  Color(0xFF121212), // 纯黑
];
