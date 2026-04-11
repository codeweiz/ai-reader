/// AiService 单元测试
///
/// 验证 AI 服务的章节总结和语境翻译功能：
/// - 未配置 API Key 时返回占位文案
/// - 已配置 API Key 时返回占位文案（当前为模拟实现）
/// - 总结内容包含章节标题和书名信息
/// - 翻译结果包含原文和译文
/// - 语言检测正确识别中文和英文
import 'package:flutter_test/flutter_test.dart';

import 'package:ai_reader/services/ai_service.dart';

void main() {
  group('AiService', () {
    group('isConfigured', () {
      test('未提供 API Key 时返回 false', () {
        final service = AiService();
        expect(service.isConfigured, isFalse);
      });

      test('提供空字符串 API Key 时返回 false', () {
        final service = AiService(apiKey: '');
        expect(service.isConfigured, isFalse);
      });

      test('提供有效 API Key 时返回 true', () {
        final service = AiService(apiKey: 'sk-test-key');
        expect(service.isConfigured, isTrue);
      });
    });

    group('summarizeChapter', () {
      test('未配置 API Key 时应返回包含章节标题的占位总结', () async {
        final service = AiService();
        final result = await service.summarizeChapter(
          chapterTitle: '第一章 觉醒',
          chapterContent: '这是一段测试内容，用于验证总结功能。',
          bookTitle: '测试书籍',
        );

        expect(result, contains('第一章 觉醒'));
        expect(result, isNotEmpty);
      });

      test('总结应包含内容字数信息', () async {
        final service = AiService();
        const content = '这是测试内容';
        final result = await service.summarizeChapter(
          chapterTitle: '序言',
          chapterContent: content,
          bookTitle: '',
        );

        expect(result, contains('${content.length}'));
      });

      test('总结应包含书名（当书名非空时）', () async {
        final service = AiService();
        final result = await service.summarizeChapter(
          chapterTitle: '第二章',
          chapterContent: '内容正文',
          bookTitle: '人间失格',
        );

        expect(result, contains('人间失格'));
      });

      test('书名为空时总结中不包含选自信息', () async {
        final service = AiService();
        final result = await service.summarizeChapter(
          chapterTitle: '第三章',
          chapterContent: '正文内容',
          bookTitle: '',
        );

        expect(result, isNot(contains('选自')));
      });

      test('章节标题为空时使用"本章"作为显示标题', () async {
        final service = AiService();
        final result = await service.summarizeChapter(
          chapterTitle: '',
          chapterContent: '正文内容',
          bookTitle: '测试',
        );

        expect(result, contains('本章'));
      });

      test('已配置 API Key 时也应返回非空总结（当前为模拟实现）', () async {
        final service = AiService(apiKey: 'sk-test-key');
        final result = await service.summarizeChapter(
          chapterTitle: '第一章',
          chapterContent: '这是测试内容。',
          bookTitle: '测试书',
        );

        expect(result, isNotEmpty);
        expect(result, contains('第一章'));
      });

      test('总结应包含 AI 功能即将上线的引导文案', () async {
        final service = AiService();
        final result = await service.summarizeChapter(
          chapterTitle: '引言',
          chapterContent: '引言内容。',
          bookTitle: '测试',
        );

        expect(result, contains('AI 总结功能即将上线'));
        expect(result, contains('想聊的时候我都在'));
      });
    });

    group('translateInContext', () {
      test('未配置 API Key 时应返回包含原文的翻译结果', () async {
        final service = AiService();
        final result = await service.translateInContext(
          selectedText: 'Hello world',
          surroundingContext: 'The program prints Hello world to the console.',
          bookTitle: 'Programming 101',
        );

        expect(result.originalText, 'Hello world');
        expect(result.translation, isNotEmpty);
        expect(result.translation, contains('语境翻译即将上线'));
      });

      test('已配置 API Key 时也应返回非空翻译结果（当前为模拟实现）', () async {
        final service = AiService(apiKey: 'sk-test-key');
        final result = await service.translateInContext(
          selectedText: 'serendipity',
        );

        expect(result.originalText, 'serendipity');
        expect(result.translation, isNotEmpty);
      });

      test('英文文本应检测为英文', () async {
        final service = AiService();
        final result = await service.translateInContext(
          selectedText: 'Hello world',
        );

        expect(result.sourceLanguage, '英文');
      });

      test('中文文本应检测为中文', () async {
        final service = AiService();
        final result = await service.translateInContext(selectedText: '你好世界');

        expect(result.sourceLanguage, '中文');
      });

      test('空文本应检测为未知', () async {
        final service = AiService();
        final result = await service.translateInContext(selectedText: '');

        expect(result.sourceLanguage, '未知');
      });

      test('应返回语境释义', () async {
        final service = AiService();
        final result = await service.translateInContext(
          selectedText: 'Hello',
          surroundingContext: 'She said Hello to the stranger.',
          bookTitle: '测试书',
        );

        expect(result.contextExplanation, isNotNull);
        expect(result.contextExplanation, isNotEmpty);
      });

      test('目标语言参数应可自定义', () async {
        final service = AiService();
        // 验证方法接受 targetLanguage 参数且不抛异常
        final result = await service.translateInContext(
          selectedText: '你好',
          targetLanguage: 'English',
        );

        expect(result.originalText, '你好');
        expect(result.translation, isNotEmpty);
      });
    });

    group('analyzePdfPage', () {
      test('应返回包含正确页码的内容', () async {
        final service = AiService();
        final result = await service.analyzePdfPage(
          pageNumber: 3,
          totalPages: 20,
        );

        expect(result.pageNumber, 3);
        expect(result.htmlContent, isNotEmpty);
        expect(result.plainText, isNotEmpty);
      });

      test('HTML 内容应包含页码信息', () async {
        final service = AiService();
        final result = await service.analyzePdfPage(
          pageNumber: 5,
          totalPages: 10,
        );

        expect(result.htmlContent, contains('5'));
      });

      test('纯文本内容应包含页码和总页数', () async {
        final service = AiService();
        final result = await service.analyzePdfPage(
          pageNumber: 7,
          totalPages: 15,
        );

        expect(result.plainText, contains('7'));
        expect(result.plainText, contains('15'));
      });

      test('第一页和最后一页均可正常解析', () async {
        final service = AiService();

        final first = await service.analyzePdfPage(
          pageNumber: 1,
          totalPages: 5,
        );
        expect(first.pageNumber, 1);

        final last = await service.analyzePdfPage(pageNumber: 5, totalPages: 5);
        expect(last.pageNumber, 5);
      });
    });

    group('convertPdfToStructured', () {
      test('应返回正确数量的页面', () async {
        final service = AiService();
        final results = await service.convertPdfToStructured(
          pdfPath: '/test/book.pdf',
          totalPages: 3,
        );

        expect(results, hasLength(3));
        expect(results[0].pageNumber, 1);
        expect(results[1].pageNumber, 2);
        expect(results[2].pageNumber, 3);
      });

      test('零页 PDF 应返回空列表', () async {
        final service = AiService();
        final results = await service.convertPdfToStructured(
          pdfPath: '/test/empty.pdf',
          totalPages: 0,
        );

        expect(results, isEmpty);
      });

      test('应调用 onProgress 回调', () async {
        final service = AiService();
        final progressUpdates = <List<int>>[];

        await service.convertPdfToStructured(
          pdfPath: '/test/book.pdf',
          totalPages: 3,
          onProgress: (current, total) {
            progressUpdates.add([current, total]);
          },
        );

        expect(progressUpdates, hasLength(3));
        expect(progressUpdates[0], [1, 3]);
        expect(progressUpdates[1], [2, 3]);
        expect(progressUpdates[2], [3, 3]);
      });

      test('不提供 onProgress 回调时不应抛异常', () async {
        final service = AiService();
        final results = await service.convertPdfToStructured(
          pdfPath: '/test/book.pdf',
          totalPages: 2,
        );

        expect(results, hasLength(2));
      });

      test('每个页面内容应包含对应的页码', () async {
        final service = AiService();
        final results = await service.convertPdfToStructured(
          pdfPath: '/test/book.pdf',
          totalPages: 3,
        );

        for (var i = 0; i < results.length; i++) {
          expect(results[i].pageNumber, i + 1);
          expect(results[i].htmlContent, isNotEmpty);
          expect(results[i].plainText, isNotEmpty);
        }
      });
    });
  });
}
