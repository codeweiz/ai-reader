/// 个人中心页面 Provider 集成测试
///
/// 验证个人中心核心逻辑：主题模式切换、
/// themeModeProvider 的正确行为。
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:ai_reader/providers/theme_provider.dart';

void main() {
  group('个人中心 — 主题切换逻辑', () {
    late ProviderContainer container;

    setUp(() {
      container = ProviderContainer();
    });

    tearDown(() {
      container.dispose();
    });

    test('默认主题模式为跟随系统', () {
      final mode = container.read(themeModeProvider);
      expect(mode, AppThemeMode.system);
    });

    test('切换到浅色模式', () {
      container.read(themeModeProvider.notifier).state = AppThemeMode.light;
      final mode = container.read(themeModeProvider);
      expect(mode, AppThemeMode.light);
    });

    test('切换到深色模式', () {
      container.read(themeModeProvider.notifier).state = AppThemeMode.dark;
      final mode = container.read(themeModeProvider);
      expect(mode, AppThemeMode.dark);
    });

    test('切换到墨水屏模式', () {
      container.read(themeModeProvider.notifier).state = AppThemeMode.eink;
      final mode = container.read(themeModeProvider);
      expect(mode, AppThemeMode.eink);
    });

    test('多次切换后保持最后的选择', () {
      container.read(themeModeProvider.notifier).state = AppThemeMode.dark;
      container.read(themeModeProvider.notifier).state = AppThemeMode.eink;
      container.read(themeModeProvider.notifier).state = AppThemeMode.light;

      final mode = container.read(themeModeProvider);
      expect(mode, AppThemeMode.light);
    });

    test('切换回跟随系统', () {
      container.read(themeModeProvider.notifier).state = AppThemeMode.dark;
      container.read(themeModeProvider.notifier).state = AppThemeMode.system;

      final mode = container.read(themeModeProvider);
      expect(mode, AppThemeMode.system);
    });
  });

  group('resolveThemeMode 转换', () {
    test('system 映射为 ThemeMode.system', () {
      expect(resolveThemeMode(AppThemeMode.system), ThemeMode.system);
    });

    test('light 映射为 ThemeMode.light', () {
      expect(resolveThemeMode(AppThemeMode.light), ThemeMode.light);
    });

    test('dark 映射为 ThemeMode.dark', () {
      expect(resolveThemeMode(AppThemeMode.dark), ThemeMode.dark);
    });

    test('eink 映射为 ThemeMode.light（E-Ink 使用浅色基底）', () {
      expect(resolveThemeMode(AppThemeMode.eink), ThemeMode.light);
    });
  });
}
