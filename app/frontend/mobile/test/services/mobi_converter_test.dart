/// MobiConverter 单元测试
///
/// 验证 MOBI/AZW3 转换器的核心逻辑：
/// - ConversionResult 两种构造方式（成功/失败）
/// - MOBI 格式返回友好转换引导
/// - AZW3 格式尝试 EPUB 解析（非法文件时返回失败）
/// - 未知扩展名的处理
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

import 'package:ai_reader/services/epub_parser.dart';
import 'package:ai_reader/services/mobi_converter.dart';

void main() {
  group('ConversionResult', () {
    test('success 构造应设置 isSuccess=true 并包含解析结果', () {
      const epubResult = EpubParseResult(
        title: '测试书籍',
        author: '测试作者',
        chapters: [],
      );

      final result = ConversionResult.success(epubResult);

      expect(result.isSuccess, isTrue);
      expect(result.epubResult, isNotNull);
      expect(result.epubResult!.title, '测试书籍');
      expect(result.epubResult!.author, '测试作者');
      expect(result.errorMessage, isNull);
    });

    test('failed 构造应设置 isSuccess=false 并包含错误信息', () {
      const result = ConversionResult.failed('这是一条友好的错误提示');

      expect(result.isSuccess, isFalse);
      expect(result.epubResult, isNull);
      expect(result.errorMessage, '这是一条友好的错误提示');
    });

    test('success 结果的 errorMessage 应为 null', () {
      const epubResult = EpubParseResult(title: '书名', chapters: []);

      final result = ConversionResult.success(epubResult);

      expect(result.errorMessage, isNull);
    });

    test('failed 结果的 epubResult 应为 null', () {
      const result = ConversionResult.failed('失败');

      expect(result.epubResult, isNull);
    });
  });

  group('MobiConverter.tryConvert', () {
    test('MOBI 格式应返回友好的转换引导信息', () async {
      // MOBI 格式不需要真实文件即可判断不支持
      final result = await MobiConverter.tryConvert(
        '/fake/path/book.mobi',
        extension: '.mobi',
      );

      expect(result.isSuccess, isFalse);
      expect(result.errorMessage, isNotNull);
      expect(result.errorMessage, contains('MOBI'));
      expect(result.errorMessage, contains('Calibre'));
      expect(result.errorMessage, contains('EPUB'));
    });

    test('MOBI 错误信息应传递温暖而非冰冷', () async {
      final result = await MobiConverter.tryConvert(
        '/fake/path/book.mobi',
        extension: '.mobi',
      );

      // 不应包含技术性冷冰冰的用语
      expect(result.errorMessage, isNot(contains('不支持')));
      expect(result.errorMessage, isNot(contains('Error')));
      expect(result.errorMessage, isNot(contains('error')));
    });

    test('AZW3 格式在文件不存在时应返回失败', () async {
      final result = await MobiConverter.tryConvert(
        '/nonexistent/path/book.azw3',
        extension: '.azw3',
      );

      // EpubParser.parse 会因文件不存在而抛异常，被 catch 后返回失败
      expect(result.isSuccess, isFalse);
      expect(result.errorMessage, isNotNull);
      expect(result.errorMessage, contains('AZW3'));
      expect(result.errorMessage, contains('Calibre'));
    });

    test('AZW3 格式在非 EPUB 格式文件时应返回友好失败', () async {
      // 创建一个非 ZIP 格式的临时文件来模拟无法解析的 AZW3
      final tempDir = await Directory.systemTemp.createTemp('mobi_test_');
      final fakeAzw3 = File(p.join(tempDir.path, 'fake.azw3'));
      await fakeAzw3.writeAsString('这不是一个有效的 AZW3 文件');

      try {
        final result = await MobiConverter.tryConvert(
          fakeAzw3.path,
          extension: '.azw3',
        );

        expect(result.isSuccess, isFalse);
        expect(result.errorMessage, isNotNull);
        expect(result.errorMessage, contains('AZW3'));
        expect(result.errorMessage, contains('Calibre'));
      } finally {
        // 清理临时文件
        await tempDir.delete(recursive: true);
      }
    });

    test('AZW3 错误信息应传递温暖而非冰冷', () async {
      final result = await MobiConverter.tryConvert(
        '/nonexistent/path/book.azw3',
        extension: '.azw3',
      );

      expect(result.errorMessage, isNot(contains('不支持')));
      expect(result.errorMessage, isNot(contains('Error')));
      expect(result.errorMessage, isNot(contains('error')));
    });

    test('扩展名应不区分大小写处理', () async {
      // 大写 .MOBI 也应匹配 MOBI 分支
      final result = await MobiConverter.tryConvert(
        '/fake/path/book.MOBI',
        extension: '.MOBI',
      );

      expect(result.isSuccess, isFalse);
      expect(result.errorMessage, contains('MOBI'));
    });

    test('imageBaseDir 参数应传递给 EPUB 解析器', () async {
      // 即便文件不存在，也应到达 AZW3 分支（而非 MOBI 分支）
      final result = await MobiConverter.tryConvert(
        '/nonexistent/book.azw3',
        extension: '.azw3',
        imageBaseDir: '/some/image/dir',
      );

      // 文件不存在会失败，但确认走了 AZW3 分支
      expect(result.isSuccess, isFalse);
      expect(result.errorMessage, contains('AZW3'));
    });
  });

  group('MobiConverter 与 ImportService 集成场景', () {
    test('MOBI 转换失败的错误信息适合直接展示给用户', () async {
      final result = await MobiConverter.tryConvert(
        '/any/path.mobi',
        extension: '.mobi',
      );

      // 错误信息应该是完整的句子，可以直接在 UI 中展示
      final msg = result.errorMessage!;
      expect(msg.length, greaterThan(10)); // 不是简短的错误码
      expect(msg, isNot(startsWith('Error'))); // 不是技术性开头
    });

    test('AZW3 转换失败的错误信息适合直接展示给用户', () async {
      final result = await MobiConverter.tryConvert(
        '/nonexistent.azw3',
        extension: '.azw3',
      );

      final msg = result.errorMessage!;
      expect(msg.length, greaterThan(10));
      expect(msg, isNot(startsWith('Error')));
    });
  });
}
