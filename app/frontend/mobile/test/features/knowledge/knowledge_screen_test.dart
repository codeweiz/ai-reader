/// 知识图谱页面 Widget 测试
///
/// 验证知识图谱占位页面的基础渲染：
/// AppBar 标题和空状态文案。
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:ai_reader/features/knowledge/screens/knowledge_screen.dart';

void main() {
  group('KnowledgeScreen 基础渲染', () {
    testWidgets('应显示 AppBar 标题"知识图谱"', (tester) async {
      await tester.pumpWidget(const MaterialApp(home: KnowledgeScreen()));

      expect(find.text('知识图谱'), findsOneWidget);
    });

    testWidgets('应显示情感化空状态文案', (tester) async {
      await tester.pumpWidget(const MaterialApp(home: KnowledgeScreen()));

      expect(find.text('知识的河流终将汇聚\n知识关联功能即将上线'), findsOneWidget);
    });

    testWidgets('应显示 hub 图标', (tester) async {
      await tester.pumpWidget(const MaterialApp(home: KnowledgeScreen()));

      expect(find.byIcon(Icons.hub), findsOneWidget);
    });
  });
}
