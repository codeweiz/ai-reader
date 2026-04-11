/// ReaderBottomBar Widget 测试
///
/// 验证阅读器底栏的总结按钮：
/// - 总结按钮显示正确图标和文字
/// - 点击总结按钮触发回调
/// - 目录和设置按钮仍正常工作
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:ai_reader/features/reader/widgets/reader_bottom_bar.dart';

void main() {
  group('ReaderBottomBar', () {
    /// 包裹 Widget 在 MaterialApp 中用于测试
    Widget buildTestWidget({
      int currentChapter = 0,
      int totalChapters = 10,
      bool visible = true,
      VoidCallback? onOpenChapterDrawer,
      VoidCallback? onSummarize,
      VoidCallback? onOpenSettings,
    }) {
      return MaterialApp(
        home: Scaffold(
          body: Stack(
            children: [
              Positioned(
                bottom: 0,
                left: 0,
                right: 0,
                child: ReaderBottomBar(
                  currentChapter: currentChapter,
                  totalChapters: totalChapters,
                  visible: visible,
                  onOpenChapterDrawer: onOpenChapterDrawer ?? () {},
                  onSummarize: onSummarize,
                  onOpenSettings: onOpenSettings ?? () {},
                ),
              ),
            ],
          ),
        ),
      );
    }

    testWidgets('可见时应显示目录、总结、设置三个按钮', (tester) async {
      await tester.pumpWidget(buildTestWidget());
      await tester.pumpAndSettle();

      expect(find.text('目录'), findsOneWidget);
      expect(find.text('总结'), findsOneWidget);
      expect(find.text('设置'), findsOneWidget);
    });

    testWidgets('总结按钮应显示 auto_awesome 图标', (tester) async {
      await tester.pumpWidget(buildTestWidget());
      await tester.pumpAndSettle();

      expect(find.byIcon(Icons.auto_awesome), findsOneWidget);
    });

    testWidgets('点击总结按钮应触发 onSummarize 回调', (tester) async {
      var summarizeCalled = false;
      await tester.pumpWidget(
        buildTestWidget(onSummarize: () => summarizeCalled = true),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('总结'));
      await tester.pump();

      expect(summarizeCalled, isTrue);
    });

    testWidgets('点击目录按钮应触发 onOpenChapterDrawer 回调', (tester) async {
      var drawerCalled = false;
      await tester.pumpWidget(
        buildTestWidget(onOpenChapterDrawer: () => drawerCalled = true),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('目录'));
      await tester.pump();

      expect(drawerCalled, isTrue);
    });

    testWidgets('点击设置按钮应触发 onOpenSettings 回调', (tester) async {
      var settingsCalled = false;
      await tester.pumpWidget(
        buildTestWidget(onOpenSettings: () => settingsCalled = true),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('设置'));
      await tester.pump();

      expect(settingsCalled, isTrue);
    });

    testWidgets('onSummarize 为 null 时总结按钮不崩溃', (tester) async {
      await tester.pumpWidget(buildTestWidget(onSummarize: null));
      await tester.pumpAndSettle();

      // 点击不应抛出异常
      await tester.tap(find.text('总结'));
      await tester.pump();
    });

    testWidgets('应显示章节进度滑块（总章节数 > 1 时）', (tester) async {
      await tester.pumpWidget(
        buildTestWidget(currentChapter: 3, totalChapters: 10),
      );
      await tester.pumpAndSettle();

      expect(find.byType(Slider), findsOneWidget);
    });

    testWidgets('总章节数为 1 时不显示进度滑块', (tester) async {
      await tester.pumpWidget(
        buildTestWidget(currentChapter: 0, totalChapters: 1),
      );
      await tester.pumpAndSettle();

      expect(find.byType(Slider), findsNothing);
    });
  });
}
