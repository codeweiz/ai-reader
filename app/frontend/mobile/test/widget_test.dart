/// 应用冒烟测试
///
/// 验证 AIReaderApp 能正常启动并渲染主页。
import 'package:flutter_test/flutter_test.dart';

import 'package:ai_reader/main.dart';

void main() {
  testWidgets('应用应能正常启动并显���主页', (WidgetTester tester) async {
    await tester.pumpWidget(const AIReaderApp());
    await tester.pumpAndSettle();

    // 验证主页标题存��
    expect(find.text('AI-Reader'), findsOneWidget);
    // 验证空状态引导文案
    expect(find.textContaining('从第一本书开始'), findsOneWidget);
  });
}
