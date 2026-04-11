/// 读后感悟页面 Widget 测试
///
/// 验证读后感悟占位页面的基础渲染：
/// AppBar 标题和空状态文案。
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:ai_reader/features/post_reading/screens/post_reading_screen.dart';

void main() {
  group('PostReadingScreen 基础渲染', () {
    testWidgets('应显示 AppBar 标题"读后感悟"', (tester) async {
      await tester.pumpWidget(const MaterialApp(home: PostReadingScreen()));

      expect(find.text('读后感悟'), findsOneWidget);
    });

    testWidgets('应显示情感化空状态文案', (tester) async {
      await tester.pumpWidget(const MaterialApp(home: PostReadingScreen()));

      expect(find.text('每本书都值得一次回味\n读后陪伴功能即将上线'), findsOneWidget);
    });

    testWidgets('应显示 psychology 图标', (tester) async {
      await tester.pumpWidget(const MaterialApp(home: PostReadingScreen()));

      expect(find.byIcon(Icons.psychology), findsOneWidget);
    });
  });
}
