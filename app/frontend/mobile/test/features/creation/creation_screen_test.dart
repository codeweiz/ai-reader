/// 创作工作台页面 Widget 测试
///
/// 验证创作工作台占位页面的基础渲染：
/// AppBar 标题和空状态文案。
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:ai_reader/features/creation/screens/creation_screen.dart';

void main() {
  group('CreationScreen 基础渲染', () {
    testWidgets('应显示 AppBar 标题"创作工作台"', (tester) async {
      await tester.pumpWidget(const MaterialApp(home: CreationScreen()));

      expect(find.text('创作工作台'), findsOneWidget);
    });

    testWidgets('应显示情感化空状态文案', (tester) async {
      await tester.pumpWidget(const MaterialApp(home: CreationScreen()));

      expect(find.text('好的想法值得被记录\n创作功能即将上线'), findsOneWidget);
    });

    testWidgets('应显示 edit_note 图标', (tester) async {
      await tester.pumpWidget(const MaterialApp(home: CreationScreen()));

      expect(find.byIcon(Icons.edit_note), findsOneWidget);
    });
  });
}
