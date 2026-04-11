/// EpubParser 单元测试
///
/// 测试 HTML 清理、图片路径重写、章节提取等核心功能。
/// 使用静态方法直接测试，不需要文件系统。
import 'package:flutter_test/flutter_test.dart';

import 'package:ai_reader/services/epub_parser.dart';

void main() {
  group('EpubParser.cleanHtml', () {
    test('应提取 body 内容并去除 script 和 style 标签', () {
      const xhtml = '''
<?xml version="1.0" encoding="utf-8"?>
<html xmlns="http://www.w3.org/1999/xhtml">
<head>
  <style type="text/css">body { font-size: 12pt; }</style>
  <script>alert("test");</script>
</head>
<body>
  <h1>Chapter One</h1>
  <p>Hello <strong>world</strong>!</p>
</body>
</html>''';

      final result = EpubParser.cleanHtml(xhtml);

      expect(result, contains('<h1>Chapter One</h1>'));
      expect(result, contains('<p>Hello <strong>world</strong>!</p>'));
      expect(result, isNot(contains('<style')));
      expect(result, isNot(contains('<script')));
      expect(result, isNot(contains('font-size: 12pt')));
      expect(result, isNot(contains('alert("test")')));
    });

    test('应保留格式标签（p, strong, em, ul, li, blockquote, h1-h6）', () {
      const xhtml = '''
<html><body>
  <h2>Title</h2>
  <p>Some <strong>bold</strong> and <em>italic</em> text.</p>
  <ul>
    <li>Item 1</li>
    <li>Item 2</li>
  </ul>
  <blockquote>A quote</blockquote>
</body></html>''';

      final result = EpubParser.cleanHtml(xhtml);

      expect(result, contains('<h2>Title</h2>'));
      expect(result, contains('<strong>bold</strong>'));
      expect(result, contains('<em>italic</em>'));
      expect(result, contains('<ul>'));
      expect(result, contains('<li>Item 1</li>'));
      expect(result, contains('<blockquote>A quote</blockquote>'));
    });

    test('没有 body 标签时应返回去除 script/style 后的原内容', () {
      const xhtml = '''
<style>p { color: red; }</style>
<h1>No Body</h1>
<p>Content here.</p>''';

      final result = EpubParser.cleanHtml(xhtml);

      expect(result, contains('<h1>No Body</h1>'));
      expect(result, contains('<p>Content here.</p>'));
      expect(result, isNot(contains('<style')));
      expect(result, isNot(contains('color: red')));
    });

    test('空内容应返回空字符串', () {
      expect(EpubParser.cleanHtml(''), isEmpty);
      expect(EpubParser.cleanHtml('   '), isEmpty);
    });

    test('应移除 body 标签自身只保留其内容', () {
      const xhtml = '<body class="chapter"><p>Text</p></body>';

      final result = EpubParser.cleanHtml(xhtml);

      expect(result, equals('<p>Text</p>'));
    });

    test('应正确处理多个 style 和 script 标签', () {
      const xhtml = '''
<html><head>
  <style>.a { color: red; }</style>
  <style>.b { color: blue; }</style>
  <script>var x = 1;</script>
  <script>var y = 2;</script>
</head><body>
  <p>Content</p>
</body></html>''';

      final result = EpubParser.cleanHtml(xhtml);

      expect(result, contains('<p>Content</p>'));
      expect(result, isNot(contains('color: red')));
      expect(result, isNot(contains('color: blue')));
      expect(result, isNot(contains('var x')));
      expect(result, isNot(contains('var y')));
    });
  });

  group('EpubParser.rewriteImagePaths', () {
    test('应将相对图片路径转为绝对 file:// 路径', () {
      const html = '<img src="images/fig1.png" alt="Figure 1"/>';
      const chapterHref = 'OEBPS/text/chapter1.xhtml';
      const imageBaseDir = '/data/books/book1_images';

      final result = EpubParser.rewriteImagePaths(
        html,
        chapterHref,
        imageBaseDir,
      );

      expect(
        result,
        contains('file:///data/books/book1_images/OEBPS/text/images/fig1.png'),
      );
    });

    test('应保留 http/https 开头的路径不变', () {
      const html = '<img src="https://example.com/img.jpg" />';
      const chapterHref = 'OEBPS/text/ch1.xhtml';
      const imageBaseDir = '/data/images';

      final result = EpubParser.rewriteImagePaths(
        html,
        chapterHref,
        imageBaseDir,
      );

      expect(result, contains('https://example.com/img.jpg'));
    });

    test('应保留 file:// 开头的路径不变', () {
      const html = '<img src="file:///tmp/existing.png" />';
      const chapterHref = 'OEBPS/text/ch1.xhtml';
      const imageBaseDir = '/data/images';

      final result = EpubParser.rewriteImagePaths(
        html,
        chapterHref,
        imageBaseDir,
      );

      expect(result, contains('file:///tmp/existing.png'));
    });

    test('应正确解析 ../images/fig.png 这样的相对路径', () {
      const html = '<img src="../images/fig.png" />';
      const chapterHref = 'OEBPS/text/chapter1.xhtml';
      const imageBaseDir = '/data/books/book1_images';

      final result = EpubParser.rewriteImagePaths(
        html,
        chapterHref,
        imageBaseDir,
      );

      expect(
        result,
        contains('file:///data/books/book1_images/OEBPS/images/fig.png'),
      );
    });

    test('应处理多个 img 标签', () {
      const html = '''
<p><img src="img1.jpg" /></p>
<p><img src="img2.png" /></p>
''';
      const chapterHref = 'content/ch1.xhtml';
      const imageBaseDir = '/tmp/images';

      final result = EpubParser.rewriteImagePaths(
        html,
        chapterHref,
        imageBaseDir,
      );

      expect(result, contains('file:///tmp/images/content/img1.jpg'));
      expect(result, contains('file:///tmp/images/content/img2.png'));
    });

    test('没有 img 标签时应返回原内容不变', () {
      const html = '<p>No images here.</p>';
      const chapterHref = 'OEBPS/text/ch1.xhtml';
      const imageBaseDir = '/data/images';

      final result = EpubParser.rewriteImagePaths(
        html,
        chapterHref,
        imageBaseDir,
      );

      expect(result, equals(html));
    });

    test('应同时支持单引号和双引号的 src 属性', () {
      const html = "<img src='relative/img.png' />";
      const chapterHref = 'OEBPS/ch.xhtml';
      const imageBaseDir = '/base';

      final result = EpubParser.rewriteImagePaths(
        html,
        chapterHref,
        imageBaseDir,
      );

      expect(result, contains('file:///base/OEBPS/relative/img.png'));
    });
  });

  group('EpubChapter', () {
    test('应同时包含纯文本和 HTML 内容', () {
      const chapter = EpubChapter(
        title: '第一章',
        content: 'Hello world',
        htmlContent: '<p>Hello <strong>world</strong></p>',
        href: 'ch1.xhtml',
      );

      expect(chapter.title, '第一章');
      expect(chapter.content, 'Hello world');
      expect(chapter.htmlContent, contains('<strong>'));
      expect(chapter.href, 'ch1.xhtml');
    });

    test('href 应为可选字段', () {
      const chapter = EpubChapter(
        title: '测试',
        content: 'text',
        htmlContent: '<p>text</p>',
      );

      expect(chapter.href, isNull);
    });
  });
}
