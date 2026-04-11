/// 应用冒烟测试
///
/// 验证 HomeScreen 能正常启动并渲染核心区域。
/// 需要 ProviderScope 包裹以提供 Riverpod 上下文，
/// 并注入内存数据库实例。
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:ai_reader/database/database.dart';
import 'package:ai_reader/features/home/screens/home_screen.dart';
import 'package:ai_reader/providers/database_provider.dart';

void main() {
  testWidgets('主页应能正常渲染核心区域', (WidgetTester tester) async {
    final db = AppDatabase(NativeDatabase.memory());

    await tester.pumpWidget(
      ProviderScope(
        overrides: [databaseProvider.overrideWithValue(db)],
        child: const MaterialApp(home: HomeScreen()),
      ),
    );
    await tester.pumpAndSettle();

    // 验证 AppBar 标题
    expect(find.text('AI-Reader'), findsOneWidget);
    // 验证问候语存在（早上好/下午好/晚上好 之一）
    expect(
      find.byWidgetPredicate(
        (widget) =>
            widget is Text &&
            (widget.data == '早上好' ||
                widget.data == '下午好' ||
                widget.data == '晚上好'),
      ),
      findsOneWidget,
    );
    // 验证阅读统计卡片
    expect(find.text('阅读概览'), findsOneWidget);

    await db.close();
  });
}
