/// M3 三套主题定义
///
/// 全局启用 Material 3，通过 ColorScheme.fromSeed 动态生成配色。
/// 暖棕色调呼应阅读器气质，搭配 ReaderTheme 和 AppSemanticColors 扩展。
library;

import 'package:flutter/material.dart';

import 'reader_theme.dart';
import 'semantic_colors.dart';

/// 应用主题工厂
///
/// 提供 Light / Dark / E-Ink 三套完整主题，每套主题包含：
/// - M3 核心 ThemeData（颜色、排版、组件样式）
/// - ReaderTheme 阅读器扩展（正文排版、背景色）
/// - AppSemanticColors 语义色扩展（标注、笔记、AI 等功能色）
class AppTheme {
  const AppTheme._();

  /// 默认种子色 — 暖棕色，呼应书籍/阅读的温暖质感
  static const Color _defaultSeed = Color(0xFFC8956C);

  /// 浅色主题 — 日间阅读
  static ThemeData light([Color? seed]) {
    final effectiveSeed = seed ?? _defaultSeed;
    final colorScheme = ColorScheme.fromSeed(
      seedColor: effectiveSeed,
      brightness: Brightness.light,
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: colorScheme,
      brightness: Brightness.light,
      // 底部导航栏样式
      navigationBarTheme: NavigationBarThemeData(
        indicatorColor: colorScheme.secondaryContainer,
        labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
      ),
      // 应用栏样式
      appBarTheme: AppBarTheme(
        centerTitle: true,
        elevation: 0,
        scrolledUnderElevation: 1,
        backgroundColor: colorScheme.surface,
        foregroundColor: colorScheme.onSurface,
      ),
      // 卡片样式
      cardTheme: CardThemeData(
        elevation: 0,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        color: colorScheme.surfaceContainerLow,
      ),
      // 注册主题扩展
      extensions: [ReaderTheme.light(), AppSemanticColors.light()],
    );
  }

  /// 深色主题 — 夜间阅读，OLED 友好
  static ThemeData dark([Color? seed]) {
    final effectiveSeed = seed ?? _defaultSeed;
    final colorScheme = ColorScheme.fromSeed(
      seedColor: effectiveSeed,
      brightness: Brightness.dark,
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: colorScheme,
      brightness: Brightness.dark,
      navigationBarTheme: NavigationBarThemeData(
        indicatorColor: colorScheme.secondaryContainer,
        labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
      ),
      appBarTheme: AppBarTheme(
        centerTitle: true,
        elevation: 0,
        scrolledUnderElevation: 1,
        backgroundColor: colorScheme.surface,
        foregroundColor: colorScheme.onSurface,
      ),
      cardTheme: CardThemeData(
        elevation: 0,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        color: colorScheme.surfaceContainerLow,
      ),
      extensions: [ReaderTheme.dark(), AppSemanticColors.dark()],
    );
  }

  /// 墨水屏主题 — 纯黑白高对比，禁用所有动画，无圆角阴影
  static ThemeData eink() {
    const colorScheme = ColorScheme.light(
      primary: Colors.black,
      onPrimary: Colors.white,
      secondary: Colors.black,
      onSecondary: Colors.white,
      surface: Colors.white,
      onSurface: Colors.black,
      error: Colors.black,
      onError: Colors.white,
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: colorScheme,
      brightness: Brightness.light,
      // 墨水屏禁用所有视觉效果
      splashFactory: NoSplash.splashFactory,
      highlightColor: Colors.transparent,
      navigationBarTheme: const NavigationBarThemeData(
        indicatorColor: Colors.black12,
        labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
      ),
      appBarTheme: const AppBarTheme(
        centerTitle: true,
        elevation: 0,
        scrolledUnderElevation: 0, // 墨水屏无阴影
        backgroundColor: Colors.white,
        foregroundColor: Colors.black,
      ),
      cardTheme: CardThemeData(
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(0), // 墨水屏无圆角
          side: const BorderSide(color: Colors.black12),
        ),
        color: Colors.white,
      ),
      extensions: [ReaderTheme.eink(), AppSemanticColors.eink()],
    );
  }
}
