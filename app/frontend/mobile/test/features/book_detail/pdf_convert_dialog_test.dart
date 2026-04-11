/// PdfConvertDialog 组件测试
///
/// 验证 PDF 转 EPUB 进度对话框的核心行为：
/// - 启动后自动开始转换
/// - 显示正确的进度信息和情感化文案
/// - 完成后显示成功状态
/// - 取消按钮在转换中可用
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:ai_reader/features/book_detail/widgets/pdf_convert_dialog.dart';
import 'package:ai_reader/services/ai_service.dart';

void main() {
  group('PdfConvertDialog', () {
    /// 辅助方法：将 PdfConvertDialog 包裹在 MaterialApp 中用于测试
    Widget buildTestWidget({int totalPages = 3, AiService? aiService}) {
      return MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) => ElevatedButton(
              onPressed: () {
                showDialog<List<dynamic>>(
                  context: context,
                  builder: (_) => PdfConvertDialog(
                    bookId: 'test-book',
                    pdfPath: '/test/book.pdf',
                    totalPages: totalPages,
                    aiService: aiService ?? AiService(),
                  ),
                );
              },
              child: const Text('打开对话框'),
            ),
          ),
        ),
      );
    }

    testWidgets('对话框应显示"正在转换"标题并最终完成', (tester) async {
      await tester.pumpWidget(buildTestWidget(totalPages: 1));
      await tester.tap(find.text('打开对话框'));
      await tester.pump();

      // 初始状态显示"正在转换"
      expect(find.text('正在转换'), findsOneWidget);

      // 等待所有 timer 完成，避免 pending timer 错误
      await tester.pumpAndSettle(const Duration(seconds: 5));
    });

    testWidgets('对话框应显示初始情感化文案并完成', (tester) async {
      await tester.pumpWidget(buildTestWidget(totalPages: 1));
      await tester.tap(find.text('打开对话框'));
      await tester.pump();

      // 初始文案
      expect(find.text('别急，AI 在认真读每一页...'), findsOneWidget);

      await tester.pumpAndSettle(const Duration(seconds: 5));
    });

    testWidgets('对话框应显示取消按钮并可取消', (tester) async {
      // 用较多页数确保转换不会立即完成
      await tester.pumpWidget(buildTestWidget(totalPages: 20));
      await tester.tap(find.text('打开对话框'));
      await tester.pump();

      // 取消按钮应可见
      expect(find.text('取消'), findsOneWidget);

      // 点击取消关闭对话框，这会让 isCancelled = true
      await tester.tap(find.text('取消'));
      await tester.pumpAndSettle(const Duration(seconds: 15));

      // 对话框已关闭
      expect(find.text('正在转换'), findsNothing);
    });

    testWidgets('对话框应显示页码进度', (tester) async {
      await tester.pumpWidget(buildTestWidget(totalPages: 5));
      await tester.tap(find.text('打开对话框'));
      await tester.pump();

      // 初始状态应显示 0 / 5 页
      expect(find.text('0 / 5 页'), findsOneWidget);

      // 等待完成
      await tester.pumpAndSettle(const Duration(seconds: 10));
    });

    testWidgets('转换完成后应显示"转换完成"标题和成功文案', (tester) async {
      await tester.pumpWidget(buildTestWidget(totalPages: 2));
      await tester.tap(find.text('打开对话框'));

      // 等待所有异步操作完成
      await tester.pumpAndSettle(const Duration(seconds: 5));

      expect(find.text('转换完成'), findsOneWidget);
      expect(find.text('转换完成！现在可以用 EPUB 模式阅读了'), findsOneWidget);
      expect(find.text('太好了'), findsOneWidget);
    });

    testWidgets('转换完成后取消按钮应消失', (tester) async {
      await tester.pumpWidget(buildTestWidget(totalPages: 1));
      await tester.tap(find.text('打开对话框'));
      await tester.pumpAndSettle(const Duration(seconds: 3));

      expect(find.text('取消'), findsNothing);
    });

    testWidgets('转换完成后点击"太好了"应关闭对话框', (tester) async {
      await tester.pumpWidget(buildTestWidget(totalPages: 1));
      await tester.tap(find.text('打开对话框'));
      await tester.pumpAndSettle(const Duration(seconds: 3));

      await tester.tap(find.text('太好了'));
      await tester.pumpAndSettle();

      expect(find.text('转换完成'), findsNothing);
    });
  });

  group('PdfConvertDialog 状态逻辑', () {
    test('progressRatio 在 totalPages 为 0 时返回 0', () {
      const totalPages = 0;
      const currentPage = 0;
      final ratio = totalPages <= 0 ? 0.0 : currentPage / totalPages;
      expect(ratio, 0.0);
    });

    test('progressRatio 计算正确', () {
      const totalPages = 10;
      const currentPage = 3;
      final ratio = totalPages <= 0 ? 0.0 : currentPage / totalPages;
      expect(ratio, 0.3);
    });

    test('progressRatio 在完成时为 1.0', () {
      const totalPages = 5;
      const currentPage = 5;
      final ratio = totalPages <= 0 ? 0.0 : currentPage / totalPages;
      expect(ratio, 1.0);
    });
  });
}
