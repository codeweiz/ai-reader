/// ReaderTopBar Widget 测试
///
/// 验证阅读器顶栏的书签按钮：
/// - 无 onToggleBookmark 时不显示书签按钮（向后兼容）
/// - 有 onToggleBookmark 时显示书签按钮
/// - isBookmarked=true 时显示实心书签图标
/// - isBookmarked=false 时显示空心书签图标
/// - 点击书签按钮触发 onToggleBookmark 回调
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:ai_reader/features/reader/widgets/reader_top_bar.dart';

void main() {
  group('ReaderTopBar', () {
    /// 构建测试 Widget
    Widget buildTestWidget({
      String title = '测试书名',
      bool visible = true,
      VoidCallback? onBack,
      bool isBookmarked = false,
      VoidCallback? onToggleBookmark,
    }) {
      return MaterialApp(
        home: Scaffold(
          body: Stack(
            children: [
              Positioned(
                top: 0,
                left: 0,
                right: 0,
                child: ReaderTopBar(
                  title: title,
                  visible: visible,
                  onBack: onBack ?? () {},
                  isBookmarked: isBookmarked,
                  onToggleBookmark: onToggleBookmark,
                ),
              ),
            ],
          ),
        ),
      );
    }

    testWidgets('应显示书名', (tester) async {
      await tester.pumpWidget(buildTestWidget(title: '三体'));
      await tester.pumpAndSettle();

      expect(find.text('三体'), findsOneWidget);
    });

    testWidgets('应显示返回按钮', (tester) async {
      await tester.pumpWidget(buildTestWidget());
      await tester.pumpAndSettle();

      expect(find.byIcon(Icons.arrow_back), findsOneWidget);
    });

    testWidgets('点击返回按钮应触发 onBack 回调', (tester) async {
      var backCalled = false;
      await tester.pumpWidget(buildTestWidget(onBack: () => backCalled = true));
      await tester.pumpAndSettle();

      await tester.tap(find.byIcon(Icons.arrow_back));
      await tester.pump();

      expect(backCalled, isTrue);
    });

    testWidgets('无 onToggleBookmark 时不应显示书签按钮', (tester) async {
      await tester.pumpWidget(buildTestWidget());
      await tester.pumpAndSettle();

      expect(find.byIcon(Icons.bookmark), findsNothing);
      expect(find.byIcon(Icons.bookmark_border), findsNothing);
    });

    testWidgets('有 onToggleBookmark 且未标记时应显示空心书签', (tester) async {
      await tester.pumpWidget(
        buildTestWidget(isBookmarked: false, onToggleBookmark: () {}),
      );
      await tester.pumpAndSettle();

      expect(find.byIcon(Icons.bookmark_border), findsOneWidget);
      expect(find.byIcon(Icons.bookmark), findsNothing);
    });

    testWidgets('有 onToggleBookmark 且已标记时应显示实心书签', (tester) async {
      await tester.pumpWidget(
        buildTestWidget(isBookmarked: true, onToggleBookmark: () {}),
      );
      await tester.pumpAndSettle();

      expect(find.byIcon(Icons.bookmark), findsOneWidget);
      expect(find.byIcon(Icons.bookmark_border), findsNothing);
    });

    testWidgets('点击书签按钮应触发 onToggleBookmark 回调', (tester) async {
      var toggleCalled = false;
      await tester.pumpWidget(
        buildTestWidget(
          isBookmarked: false,
          onToggleBookmark: () => toggleCalled = true,
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byIcon(Icons.bookmark_border));
      await tester.pump();

      expect(toggleCalled, isTrue);
    });

    testWidgets('未标记时 tooltip 应为"添加书签"', (tester) async {
      await tester.pumpWidget(
        buildTestWidget(isBookmarked: false, onToggleBookmark: () {}),
      );
      await tester.pumpAndSettle();

      final iconButton = tester.widget<IconButton>(
        find.ancestor(
          of: find.byIcon(Icons.bookmark_border),
          matching: find.byType(IconButton),
        ),
      );
      expect(iconButton.tooltip, '添加书签');
    });

    testWidgets('已标记时 tooltip 应为"移除书签"', (tester) async {
      await tester.pumpWidget(
        buildTestWidget(isBookmarked: true, onToggleBookmark: () {}),
      );
      await tester.pumpAndSettle();

      final iconButton = tester.widget<IconButton>(
        find.ancestor(
          of: find.byIcon(Icons.bookmark),
          matching: find.byType(IconButton),
        ),
      );
      expect(iconButton.tooltip, '移除书签');
    });
  });
}
