/// 主题 Provider 测试
///
/// 验证主题模式枚举和 ThemeMode 转换逻辑。
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:ai_reader/providers/theme_provider.dart';

void main() {
  group('AppThemeMode', () {
    test('应包含四种模式', () {
      expect(AppThemeMode.values, hasLength(4));
      expect(
        AppThemeMode.values,
        containsAll([
          AppThemeMode.system,
          AppThemeMode.light,
          AppThemeMode.dark,
          AppThemeMode.eink,
        ]),
      );
    });
  });

  group('resolveThemeMode', () {
    test('system 应转换为 ThemeMode.system', () {
      expect(resolveThemeMode(AppThemeMode.system), ThemeMode.system);
    });

    test('light 应转换为 ThemeMode.light', () {
      expect(resolveThemeMode(AppThemeMode.light), ThemeMode.light);
    });

    test('dark 应转换为 ThemeMode.dark', () {
      expect(resolveThemeMode(AppThemeMode.dark), ThemeMode.dark);
    });

    test('eink 应转换为 ThemeMode.light（墨水屏使用浅色基底）', () {
      expect(resolveThemeMode(AppThemeMode.eink), ThemeMode.light);
    });
  });

  group('themeModeProvider', () {
    test('默认值应为 system', () {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      expect(container.read(themeModeProvider), AppThemeMode.system);
    });

    test('应能切换主题模式', () {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      container.read(themeModeProvider.notifier).state = AppThemeMode.dark;
      expect(container.read(themeModeProvider), AppThemeMode.dark);
    });
  });
}
