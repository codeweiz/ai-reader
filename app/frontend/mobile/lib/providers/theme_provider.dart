/// 主题 Provider
///
/// 管理当前主题模式（light / dark / eink / system），
/// 持久化到本地存储，应用重启后恢复用户偏好。
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// 主题模式枚举
///
/// system: 跟随系统设置
/// light: 浅色模式
/// dark: 深色模式
/// eink: 墨水屏模式
enum AppThemeMode { system, light, dark, eink }

/// 主题模式 Provider
///
/// 默认跟随系统，用户可手动切换。
/// 后续可通过 Hive 持久化用户选择。
final themeModeProvider = StateProvider<AppThemeMode>(
  (ref) => AppThemeMode.system,
);

/// 将 AppThemeMode 转换为 Flutter ThemeMode
///
/// E-Ink 模式使用浅色主题基底（纯黑白），通过 ThemeData 区分。
ThemeMode resolveThemeMode(AppThemeMode mode) {
  switch (mode) {
    case AppThemeMode.system:
      return ThemeMode.system;
    case AppThemeMode.light:
    case AppThemeMode.eink:
      return ThemeMode.light;
    case AppThemeMode.dark:
      return ThemeMode.dark;
  }
}
