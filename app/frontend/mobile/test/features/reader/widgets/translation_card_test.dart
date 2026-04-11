/// TranslationCard Widget 测试
///
/// 验证语境翻译卡片的 UI 状态切换：
/// - 加载中显示进度指示器和等待文案
/// - 加载完成显示原文和译文
/// - 加载失败显示错误文案
/// - "知道了"按钮可以关闭面板
/// - 源语言标签正确显示
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:ai_reader/features/reader/widgets/translation_card.dart';
import 'package:ai_reader/services/ai_service.dart';

/// 慢速 AI 服务 — 用于测试加载状态
///
/// 通过 Completer 控制响应时机，让测试可以观察到加载中间状态。
class _SlowAiService extends AiService {
  final Completer<TranslationResult> completer = Completer<TranslationResult>();

  @override
  Future<TranslationResult> translateInContext({
    required String selectedText,
    String? surroundingContext,
    String? bookTitle,
    String targetLanguage = '中文',
  }) {
    return completer.future;
  }
}

/// 失败的 AI 服务 — 用于测试错误状态
class _FailingAiService extends AiService {
  @override
  Future<TranslationResult> translateInContext({
    required String selectedText,
    String? surroundingContext,
    String? bookTitle,
    String targetLanguage = '中文',
  }) {
    return Future.error(Exception('网络连接失败'));
  }
}

void main() {
  group('TranslationCard', () {
    /// 包裹 Widget 在 MaterialApp 中用于测试
    Widget buildTestWidget(
      AiService aiService, {
      String selectedText = 'Hello world',
    }) {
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
                  builder: (sheetContext) => TranslationCard(
                    selectedText: selectedText,
                    chapterContent:
                        'The program prints Hello world to the console.',
                    bookTitle: '测试书籍',
                    aiService: aiService,
                  ),
                );
              },
              child: const Text('打开翻译'),
            ),
          ),
        ),
      );
    }

    testWidgets('应显示加载状态和等待文案', (tester) async {
      final slowService = _SlowAiService();
      await tester.pumpWidget(buildTestWidget(slowService));

      // 点击按钮打开 BottomSheet
      await tester.tap(find.text('打开翻译'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 200));

      // 应显示加载指示器和等待文案
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      expect(find.text('AI 正在理解这段话...'), findsOneWidget);

      // 完成 future 以避免测试泄漏
      slowService.completer.complete(
        const TranslationResult(
          originalText: 'Hello world',
          translation: '你好世界',
          sourceLanguage: '英文',
        ),
      );
      await tester.pumpAndSettle();
    });

    testWidgets('加载完成后应显示原文和译文', (tester) async {
      final service = AiService();
      await tester.pumpWidget(buildTestWidget(service));

      await tester.tap(find.text('打开翻译'));
      await tester.pump();
      await tester.pumpAndSettle();

      // 应显示翻译结果（包含原文）
      expect(find.byType(CircularProgressIndicator), findsNothing);
      expect(find.text('Hello world'), findsOneWidget);
      // 译文应包含占位文案
      expect(find.textContaining('语境翻译即将上线'), findsOneWidget);
    });

    testWidgets('加载失败时应显示错误文案', (tester) async {
      final failingService = _FailingAiService();
      await tester.pumpWidget(buildTestWidget(failingService));

      await tester.tap(find.text('打开翻译'));
      await tester.pump();
      await tester.pumpAndSettle();

      // 应显示错误文案
      expect(find.text('AI 走神了，马上回来'), findsOneWidget);
      expect(find.byIcon(Icons.cloud_off_rounded), findsOneWidget);
    });

    testWidgets('应显示"语境翻译"标题', (tester) async {
      final service = AiService();
      await tester.pumpWidget(buildTestWidget(service));

      await tester.tap(find.text('打开翻译'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 200));

      expect(find.text('语境翻译'), findsOneWidget);
    });

    testWidgets('应显示 translate 图标', (tester) async {
      final service = AiService();
      await tester.pumpWidget(buildTestWidget(service));

      await tester.tap(find.text('打开翻译'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 200));

      expect(find.byIcon(Icons.translate), findsOneWidget);
    });

    testWidgets('应显示"知道了"关闭按钮', (tester) async {
      final service = AiService();
      await tester.pumpWidget(buildTestWidget(service));

      await tester.tap(find.text('打开翻译'));
      await tester.pump();
      await tester.pumpAndSettle();

      expect(find.text('知道了'), findsOneWidget);
    });

    testWidgets('点击"知道了"应关闭面板', (tester) async {
      final service = AiService();
      await tester.pumpWidget(buildTestWidget(service));

      // 打开面板
      await tester.tap(find.text('打开翻译'));
      await tester.pump();
      await tester.pumpAndSettle();

      // 确认面板已打开
      expect(find.text('语境翻译'), findsOneWidget);

      // 点击关闭
      await tester.tap(find.text('知道了'));
      await tester.pumpAndSettle();

      // 面板应已关闭
      expect(find.text('语境翻译'), findsNothing);
    });

    testWidgets('加载完成后应显示源语言标签', (tester) async {
      final service = AiService();
      await tester.pumpWidget(buildTestWidget(service));

      await tester.tap(find.text('打开翻译'));
      await tester.pump();
      await tester.pumpAndSettle();

      // 英文文本应显示 "英文" 标签
      expect(find.text('英文'), findsOneWidget);
    });

    testWidgets('应显示语境释义', (tester) async {
      final service = AiService();
      await tester.pumpWidget(buildTestWidget(service));

      await tester.tap(find.text('打开翻译'));
      await tester.pump();
      await tester.pumpAndSettle();

      // 语境释义文案
      expect(find.textContaining('配置 API Key'), findsOneWidget);
    });
  });
}
