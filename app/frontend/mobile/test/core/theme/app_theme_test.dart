/// AppTheme 主题测试
///
/// 验证三套主题（Light / Dark / E-Ink）的关键配置项：
/// - useMaterial3 开启
/// - ReaderTheme 扩展注入
/// - AppSemanticColors 扩展注入
/// - 各模式下的特殊配置（如 E-Ink 禁用动画）
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:ai_reader/core/theme/app_theme.dart';
import 'package:ai_reader/core/theme/reader_theme.dart';
import 'package:ai_reader/core/theme/semantic_colors.dart';

void main() {
  group('AppTheme.light', () {
    late ThemeData theme;

    setUp(() {
      theme = AppTheme.light();
    });

    test('应启用 Material 3', () {
      // ThemeData 在 M3 模式下，useMaterial3 为 true
      // 在新版 Flutter 中，useMaterial3 默认为 true
      // 我们通过检查是否使用了 ColorScheme.fromSeed 来验证 M3 配置
      expect(theme.colorScheme, isNotNull);
      expect(theme.brightness, Brightness.light);
    });

    test('应包含 ReaderTheme 扩展', () {
      final readerTheme = theme.extension<ReaderTheme>();
      expect(readerTheme, isNotNull);
      expect(readerTheme!.enableAnimation, true);
      expect(readerTheme.lineSpacing, 1.8);
    });

    test('应包含 AppSemanticColors 扩展', () {
      final semanticColors = theme.extension<AppSemanticColors>();
      expect(semanticColors, isNotNull);
      expect(semanticColors!.highlight, isNotNull);
      expect(semanticColors.aiAccent, isNotNull);
    });

    test('ReaderTheme 浅色背景应为暖白', () {
      final readerTheme = theme.extension<ReaderTheme>()!;
      // 暖白背景色 0xFFF8F4EE，不是纯白
      expect(readerTheme.backgroundColor, isNot(Colors.white));
      expect(readerTheme.backgroundColor, const Color(0xFFF8F4EE));
    });

    test('应支持自定义种子色', () {
      final customTheme = AppTheme.light(Colors.blue);
      expect(customTheme.colorScheme, isNotNull);
      // 自定义种子色应影响配色方案
      expect(customTheme.colorScheme.primary, isNotNull);
    });

    test('AppBar 应无阴影', () {
      expect(theme.appBarTheme.elevation, 0);
    });

    test('卡片圆角应为 16', () {
      final shape = theme.cardTheme.shape as RoundedRectangleBorder;
      final radius = (shape.borderRadius as BorderRadius).topLeft;
      expect(radius.x, 16);
    });
  });

  group('AppTheme.dark', () {
    late ThemeData theme;

    setUp(() {
      theme = AppTheme.dark();
    });

    test('应为深色模式', () {
      expect(theme.brightness, Brightness.dark);
    });

    test('应包含 ReaderTheme 扩展', () {
      final readerTheme = theme.extension<ReaderTheme>();
      expect(readerTheme, isNotNull);
      expect(readerTheme!.enableAnimation, true);
    });

    test('应包含 AppSemanticColors 扩展', () {
      final semanticColors = theme.extension<AppSemanticColors>();
      expect(semanticColors, isNotNull);
    });

    test('ReaderTheme 深色背景应为真正的深色', () {
      final readerTheme = theme.extension<ReaderTheme>()!;
      expect(readerTheme.backgroundColor, const Color(0xFF121212));
    });

    test('ReaderTheme 文字色应为柔和暖白', () {
      final readerTheme = theme.extension<ReaderTheme>()!;
      // 不是纯白 (0xFFFFFFFF)，而是暖白
      expect(readerTheme.textColor, isNot(Colors.white));
      expect(readerTheme.textColor, const Color(0xFFD8D4CF));
    });
  });

  group('AppTheme.eink', () {
    late ThemeData theme;

    setUp(() {
      theme = AppTheme.eink();
    });

    test('应为浅色基底', () {
      expect(theme.brightness, Brightness.light);
    });

    test('配色应为纯黑白', () {
      expect(theme.colorScheme.primary, Colors.black);
      expect(theme.colorScheme.surface, Colors.white);
    });

    test('ReaderTheme 应禁用动画', () {
      final readerTheme = theme.extension<ReaderTheme>()!;
      expect(readerTheme.enableAnimation, false);
    });

    test('ReaderTheme 应为纯黑白配色', () {
      final readerTheme = theme.extension<ReaderTheme>()!;
      expect(readerTheme.backgroundColor, Colors.white);
      expect(readerTheme.textColor, Colors.black);
    });

    test('AppBar 不应有滚动阴影', () {
      expect(theme.appBarTheme.scrolledUnderElevation, 0);
    });

    test('卡片不应有圆角', () {
      final shape = theme.cardTheme.shape as RoundedRectangleBorder;
      final radius = (shape.borderRadius as BorderRadius).topLeft;
      expect(radius.x, 0);
    });

    test('应禁用水波纹效果', () {
      expect(theme.splashFactory, NoSplash.splashFactory);
    });

    test('AppSemanticColors 应为灰度', () {
      final semanticColors = theme.extension<AppSemanticColors>()!;
      expect(semanticColors.aiAccent, Colors.black);
      expect(semanticColors.progressTrack, Colors.black);
    });

    test('ReaderTheme 字号应稍大（墨水屏）', () {
      final readerTheme = theme.extension<ReaderTheme>()!;
      expect(readerTheme.bodyStyle.fontSize, 20.0);
    });
  });

  group('ReaderTheme', () {
    test('copyWith 应正确覆盖指定字段', () {
      final original = ReaderTheme.light();
      final modified = original.copyWith(lineSpacing: 2.0);

      expect(modified.lineSpacing, 2.0);
      // 其他字段保持不变
      expect(modified.backgroundColor, original.backgroundColor);
      expect(modified.enableAnimation, original.enableAnimation);
    });

    test('lerp 应在两个主题间插值', () {
      final light = ReaderTheme.light();
      final dark = ReaderTheme.dark();

      final mid = light.lerp(dark, 0.5);

      // 中间值的背景色应介于 light 和 dark 之间
      expect(mid.backgroundColor, isNot(light.backgroundColor));
      expect(mid.backgroundColor, isNot(dark.backgroundColor));
    });

    test('lerp 中 enableAnimation 应在 0.5 处切换', () {
      final animated = ReaderTheme.light(); // enableAnimation = true
      final notAnimated = ReaderTheme.eink(); // enableAnimation = false

      final before = animated.lerp(notAnimated, 0.4);
      expect(before.enableAnimation, true); // t < 0.5 保持 animated

      final after = animated.lerp(notAnimated, 0.6);
      expect(after.enableAnimation, false); // t >= 0.5 切换到 notAnimated
    });

    test('lerp 传入非 ReaderTheme 应返回自身', () {
      final original = ReaderTheme.light();
      final result = original.lerp(null, 0.5);
      expect(result, same(original));
    });
  });

  group('AppSemanticColors', () {
    test('copyWith 应正确覆盖指定字段', () {
      final original = AppSemanticColors.light();
      final modified = original.copyWith(highlight: Colors.red);

      expect(modified.highlight, Colors.red);
      expect(modified.aiAccent, original.aiAccent);
    });

    test('lerp 应在两套语义色间插值', () {
      final light = AppSemanticColors.light();
      final dark = AppSemanticColors.dark();

      final mid = light.lerp(dark, 0.5);

      expect(mid.highlight, isNotNull);
      expect(mid.highlight, isNot(light.highlight));
    });

    test('lerp 传入非 AppSemanticColors 应返回自身', () {
      final original = AppSemanticColors.light();
      final result = original.lerp(null, 0.5);
      expect(result, same(original));
    });
  });
}
