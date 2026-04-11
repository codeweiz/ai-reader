/// AI 对话页面 Widget 测试
///
/// 验证 AI 对话页面的基础渲染：
/// 空状态文案显示、输入框禁用状态。
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:ai_reader/features/ai_chat/screens/ai_chat_screen.dart';

void main() {
  group('AiChatScreen 基础渲染', () {
    testWidgets('应显示 AppBar 标题"AI 阅读伙伴"', (tester) async {
      await tester.pumpWidget(const MaterialApp(home: AiChatScreen()));

      expect(find.text('AI 阅读伙伴'), findsOneWidget);
    });

    testWidgets('应显示空状态文案"想聊的时候我都在"', (tester) async {
      await tester.pumpWidget(const MaterialApp(home: AiChatScreen()));

      expect(find.text('想聊的时候我都在'), findsOneWidget);
    });

    testWidgets('应显示功能即将上线提示', (tester) async {
      await tester.pumpWidget(const MaterialApp(home: AiChatScreen()));

      expect(find.text('AI 功能即将上线，敬请期待'), findsOneWidget);
    });

    testWidgets('应显示 auto_awesome 图标', (tester) async {
      await tester.pumpWidget(const MaterialApp(home: AiChatScreen()));

      expect(find.byIcon(Icons.auto_awesome), findsOneWidget);
    });

    testWidgets('底部输入框应处于禁用状态', (tester) async {
      await tester.pumpWidget(const MaterialApp(home: AiChatScreen()));

      // 找到 TextField 并验证其 enabled 属性
      final textField = tester.widget<TextField>(find.byType(TextField));
      expect(textField.enabled, isFalse);
    });

    testWidgets('输入框应显示占位文本', (tester) async {
      await tester.pumpWidget(const MaterialApp(home: AiChatScreen()));

      expect(find.text('AI 回来后可以聊聊...'), findsOneWidget);
    });
  });
}
