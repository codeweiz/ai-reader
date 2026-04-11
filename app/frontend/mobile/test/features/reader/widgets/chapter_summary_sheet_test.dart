/// ChapterSummarySheet Widget 测试
///
/// 验证章节总结面板的 UI 状态切换：
/// - 加载中显示进度指示器和等待文案
/// - 加载完成显示总结内容
/// - 加载失败显示错误文案
/// - "知道了"按钮可以关闭面板
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:ai_reader/features/reader/widgets/chapter_summary_sheet.dart';
import 'package:ai_reader/services/ai_service.dart';

/// 慢速 AI 服务 — 用于测试加载状态
///
/// 通过 Completer 控制响应时机，让测试可以观察到加载中间状态。
class _SlowAiService extends AiService {
  final Completer<String> completer = Completer<String>();

  @override
  Future<String> summarizeChapter({
    required String chapterTitle,
    required String chapterContent,
    required String bookTitle,
  }) {
    return completer.future;
  }
}

/// 失败的 AI 服务 — 用于测试错误状态
class _FailingAiService extends AiService {
  @override
  Future<String> summarizeChapter({
    required String chapterTitle,
    required String chapterContent,
    required String bookTitle,
  }) {
    return Future.error(Exception('网络连接失败'));
  }
}

void main() {
  group('ChapterSummarySheet', () {
    /// 包裹 Widget 在 MaterialApp 中用于测试
    Widget buildTestWidget(AiService aiService) {
      return MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) => ElevatedButton(
              onPressed: () {
                showModalBottomSheet(
                  context: context,
                  isScrollControlled: true,
                  shape: const RoundedRectangleBorder(
                    borderRadius: BorderRadius.vertical(
                      top: Radius.circular(28),
                    ),
                  ),
                  builder: (sheetContext) => ChapterSummarySheet(
                    chapterTitle: '第一章 测试',
                    chapterContent: '这是测试章节的内容。',
                    bookTitle: '测试书籍',
                    aiService: aiService,
                  ),
                );
              },
              child: const Text('打开总结'),
            ),
          ),
        ),
      );
    }

    testWidgets('应显示加载状态和等待文案', (tester) async {
      // 使用慢速服务，让加载状态可观察
      final slowService = _SlowAiService();
      await tester.pumpWidget(buildTestWidget(slowService));

      // 点击按钮打开 BottomSheet
      await tester.tap(find.text('打开总结'));
      await tester.pump(); // 触发 BottomSheet 动画
      await tester.pump(const Duration(milliseconds: 200)); // 等待动画

      // 应显示加载指示器和等待文案
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      expect(find.text('AI 正在认真读这一章...'), findsOneWidget);

      // 完成 future 以避免测试泄漏
      slowService.completer.complete('总结内容');
      await tester.pumpAndSettle();
    });

    testWidgets('加载完成后应显示总结内容', (tester) async {
      final service = AiService();
      await tester.pumpWidget(buildTestWidget(service));

      // 点击打开 BottomSheet
      await tester.tap(find.text('打开总结'));
      await tester.pump();
      await tester.pumpAndSettle();

      // 应显示总结内容（包含章节标题）
      expect(find.byType(CircularProgressIndicator), findsNothing);
      expect(find.textContaining('第一章 测试'), findsOneWidget);
    });

    testWidgets('加载失败时应显示错误文案', (tester) async {
      final failingService = _FailingAiService();
      await tester.pumpWidget(buildTestWidget(failingService));

      await tester.tap(find.text('打开总结'));
      await tester.pump();
      await tester.pumpAndSettle();

      // 应显示错误文案
      expect(find.text('AI 走神了，马上回来'), findsOneWidget);
      expect(find.byIcon(Icons.cloud_off_rounded), findsOneWidget);
    });

    testWidgets('应显示"章节要点"标题', (tester) async {
      final service = AiService();
      await tester.pumpWidget(buildTestWidget(service));

      await tester.tap(find.text('打开总结'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 200));

      expect(find.text('章节要点'), findsOneWidget);
    });

    testWidgets('应显示 auto_awesome 图标', (tester) async {
      final service = AiService();
      await tester.pumpWidget(buildTestWidget(service));

      await tester.tap(find.text('打开总结'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 200));

      expect(find.byIcon(Icons.auto_awesome), findsOneWidget);
    });

    testWidgets('应显示"知道了"关闭按钮', (tester) async {
      final service = AiService();
      await tester.pumpWidget(buildTestWidget(service));

      await tester.tap(find.text('打开总结'));
      await tester.pump();
      await tester.pumpAndSettle();

      expect(find.text('知道了'), findsOneWidget);
    });

    testWidgets('点击"知道了"应关闭面板', (tester) async {
      final service = AiService();
      await tester.pumpWidget(buildTestWidget(service));

      // 打开面板
      await tester.tap(find.text('打开总结'));
      await tester.pump();
      await tester.pumpAndSettle();

      // 确认面板已打开
      expect(find.text('章节要点'), findsOneWidget);

      // 点击关闭
      await tester.tap(find.text('知道了'));
      await tester.pumpAndSettle();

      // 面板应已关闭
      expect(find.text('章节要点'), findsNothing);
    });
  });
}
