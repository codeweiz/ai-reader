/// TxtParser 单元测试
///
/// 测试智能分章、纯文本转 HTML、HTML 转义等核心功能。
/// 使用静态方法直接测试，不需要文件系统。
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'package:ai_reader/services/txt_parser.dart';

void main() {
  group('TxtParser.splitChapters', () {
    test('应按"第X章"模式分章', () {
      const text = '''前言内容在这里。

第一章 开始
这是第一章的正文内容。
包含多个段落。

第二章 发展
这是第二章的正文内容。

第三章 结束
这是第三章的正文内容。''';

      final chapters = TxtParser.splitChapters(text);

      // 前言 + 3 章 = 4 章
      expect(chapters.length, 4);
      expect(chapters[0].title, '前言');
      expect(chapters[0].content, contains('前言内容'));
      expect(chapters[1].title, '第一章 开始');
      expect(chapters[1].content, contains('第一章的正文'));
      expect(chapters[2].title, '第二章 发展');
      expect(chapters[3].title, '第三章 结束');
    });

    test('应按阿拉伯数字"第X章"模式分章', () {
      const text = '''第1章 启程
启程的故事开始了。

第2章 旅途
旅途中遇到了很多事。

第3章 归来
终于回到了家乡。''';

      final chapters = TxtParser.splitChapters(text);

      expect(chapters.length, 3);
      expect(chapters[0].title, '第1章 启程');
      expect(chapters[1].title, '第2章 旅途');
      expect(chapters[2].title, '第3章 归来');
    });

    test('应按"Chapter X"模式分章', () {
      const text = '''Chapter 1 Introduction
This is the introduction.

Chapter 2 The Journey
This is the journey.

Chapter 3 The End
This is the end.''';

      final chapters = TxtParser.splitChapters(text);

      expect(chapters.length, 3);
      expect(chapters[0].title, 'Chapter 1 Introduction');
      expect(chapters[1].title, 'Chapter 2 The Journey');
      expect(chapters[2].title, 'Chapter 3 The End');
    });

    test('应按"CHAPTER X"大写模式分章', () {
      const text = '''CHAPTER 1
First chapter content.

CHAPTER 2
Second chapter content.''';

      final chapters = TxtParser.splitChapters(text);

      expect(chapters.length, 2);
      expect(chapters[0].title, 'CHAPTER 1');
      expect(chapters[1].title, 'CHAPTER 2');
    });

    test('应按中文序号"一、二、"模式分章', () {
      const text = '''一、基础概念
基础概念的内容。

二、进阶技巧
进阶技巧的内容。

三、实战应用
实战应用的内容。''';

      final chapters = TxtParser.splitChapters(text);

      expect(chapters.length, 3);
      expect(chapters[0].title, '一、基础概念');
      expect(chapters[1].title, '二、进阶技巧');
      expect(chapters[2].title, '三、实战应用');
    });

    test('应按"第X节"模式分章', () {
      const text = '''第一节 引言
引言内容。

第二节 论述
论述内容。''';

      final chapters = TxtParser.splitChapters(text);

      expect(chapters.length, 2);
      expect(chapters[0].title, '第一节 引言');
      expect(chapters[1].title, '第二节 论述');
    });

    test('应按"第X回"模式分章（古典小说）', () {
      const text = '''第一回 甄士隐梦幻识通灵
话说前朝某某事。

第二回 贾夫人仙逝扬州城
话说贾某某。''';

      final chapters = TxtParser.splitChapters(text);

      expect(chapters.length, 2);
      expect(chapters[0].title, '第一回 甄士隐梦幻识通灵');
      expect(chapters[1].title, '第二回 贾夫人仙逝扬州城');
    });

    test('应按"Part X"模式分章', () {
      const text = '''Part 1
The beginning of the story.

Part 2
The middle of the story.

Part 3
The end of the story.''';

      final chapters = TxtParser.splitChapters(text);

      expect(chapters.length, 3);
      expect(chapters[0].title, 'Part 1');
      expect(chapters[1].title, 'Part 2');
      expect(chapters[2].title, 'Part 3');
    });

    test('无章节标题时应按固定字数分章', () {
      // 创建一段超过 defaultChapterSize 的纯文本
      final longText = '这是一段测试文本。' * 1000; // 约 9000 字

      final chapters = TxtParser.splitChapters(longText);

      expect(chapters.length, greaterThan(1));
      // 所有章节应以"第 X 节"命名
      for (final ch in chapters) {
        expect(ch.title, matches(RegExp(r'^第 \d+ 节$')));
      }
    });

    test('短文本无章节标题时应返回一章', () {
      const text = '这是一段很短的文本，不需要分章。';

      final chapters = TxtParser.splitChapters(text);

      expect(chapters.length, 1);
      expect(chapters[0].title, '全文');
      expect(chapters[0].content, text);
    });

    test('空文本应返回空列表', () {
      final chapters = TxtParser.splitChapters('');

      expect(chapters, isEmpty);
    });

    test('纯空白文本应返回空列表', () {
      final chapters = TxtParser.splitChapters('   \n\n   \t  ');

      expect(chapters, isEmpty);
    });

    test('第一个章节标题之前有内容时应生成"前言"章节', () {
      const text = '''这是书籍的序言，介绍了作者的写作背景。

第一章 正文开始
正文从这里开始了。

第二章 继续
故事还在继续。''';

      final chapters = TxtParser.splitChapters(text);

      expect(chapters.length, 3);
      expect(chapters[0].title, '前言');
      expect(chapters[0].content, contains('序言'));
      expect(chapters[1].title, '第一章 正文开始');
    });

    test('第一个章节标题在开头时不应生成空前言', () {
      const text = '''第一章 直接开始
正文内容。

第二章 继续
继续的内容。''';

      final chapters = TxtParser.splitChapters(text);

      expect(chapters.length, 2);
      expect(chapters[0].title, '第一章 直接开始');
    });

    test('每章应同时包含纯文本和 HTML 内容', () {
      const text = '''第一章 测试
这是正文段落一。

这是正文段落二。''';

      final chapters = TxtParser.splitChapters(text);

      expect(chapters.length, 1);
      expect(chapters[0].content, isNotEmpty);
      expect(chapters[0].htmlContent, contains('<p>'));
    });
  });

  group('TxtParser.textToHtml', () {
    test('应将段落包装为 <p> 标签', () {
      const text = '第一段内容。\n\n第二段内容。\n\n第三段内容。';

      final html = TxtParser.textToHtml(text);

      expect(html, contains('<p>第一段内容。</p>'));
      expect(html, contains('<p>第二段内容。</p>'));
      expect(html, contains('<p>第三段内容。</p>'));
    });

    test('应转义 HTML 特殊字符', () {
      const text = '包含 <html> 标签 & "引号" 的文本';

      final html = TxtParser.textToHtml(text);

      expect(html, contains('&lt;html&gt;'));
      expect(html, contains('&amp;'));
      expect(html, contains('&quot;引号&quot;'));
      // 确保不包含未转义的特殊字符
      expect(html, isNot(contains('<html>')));
    });

    test('应跳过空行', () {
      const text = '段落一。\n\n\n\n段落二。';

      final html = TxtParser.textToHtml(text);

      // 只应生成两个 <p> 标签
      expect(RegExp(r'<p>').allMatches(html).length, 2);
    });

    test('段落内的单换行应转为 <br>', () {
      const text = '第一行\n第二行\n第三行';

      final html = TxtParser.textToHtml(text);

      expect(html, contains('<br>'));
      expect(html, contains('第一行'));
      expect(html, contains('第二行'));
      expect(html, contains('第三行'));
    });

    test('空文本应返回空字符串', () {
      expect(TxtParser.textToHtml(''), isEmpty);
    });

    test('纯空白文本应返回空字符串', () {
      expect(TxtParser.textToHtml('   \n\n   '), isEmpty);
    });
  });

  group('TxtParser.escapeHtml', () {
    test('应转义 & 字符', () {
      expect(TxtParser.escapeHtml('A & B'), 'A &amp; B');
    });

    test('应转义 < 和 > 字符', () {
      expect(TxtParser.escapeHtml('<div>'), '&lt;div&gt;');
    });

    test('应转义 " 字符', () {
      expect(TxtParser.escapeHtml('a "b" c'), 'a &quot;b&quot; c');
    });

    test('无特殊字符时应返回原文', () {
      const text = '普通文本没有特殊字符';
      expect(TxtParser.escapeHtml(text), text);
    });

    test('应同时处理多种特殊字符', () {
      expect(
        TxtParser.escapeHtml('<a href="url">link</a> & more'),
        '&lt;a href=&quot;url&quot;&gt;link&lt;/a&gt; &amp; more',
      );
    });
  });

  group('TxtParser.chapterPattern', () {
    test('应匹配"第X章"格式', () {
      expect(TxtParser.chapterPattern.hasMatch('第一章'), isTrue);
      expect(TxtParser.chapterPattern.hasMatch('第十二章'), isTrue);
      expect(TxtParser.chapterPattern.hasMatch('第100章'), isTrue);
      expect(TxtParser.chapterPattern.hasMatch('第一百二十三章'), isTrue);
    });

    test('应匹配"第X节/回/篇/卷"格式', () {
      expect(TxtParser.chapterPattern.hasMatch('第一节'), isTrue);
      expect(TxtParser.chapterPattern.hasMatch('第三回'), isTrue);
      expect(TxtParser.chapterPattern.hasMatch('第二篇'), isTrue);
      expect(TxtParser.chapterPattern.hasMatch('第一卷'), isTrue);
    });

    test('应匹配"Chapter X"格式', () {
      expect(TxtParser.chapterPattern.hasMatch('Chapter 1'), isTrue);
      expect(TxtParser.chapterPattern.hasMatch('Chapter 42'), isTrue);
    });

    test('应匹配"CHAPTER X"格式', () {
      expect(TxtParser.chapterPattern.hasMatch('CHAPTER 1'), isTrue);
      expect(TxtParser.chapterPattern.hasMatch('CHAPTER 99'), isTrue);
    });

    test('应匹配"Part X"格式', () {
      expect(TxtParser.chapterPattern.hasMatch('Part 1'), isTrue);
      expect(TxtParser.chapterPattern.hasMatch('PART 3'), isTrue);
    });

    test('应匹配中文序号格式', () {
      expect(TxtParser.chapterPattern.hasMatch('一、'), isTrue);
      expect(TxtParser.chapterPattern.hasMatch('二、'), isTrue);
      expect(TxtParser.chapterPattern.hasMatch('十、'), isTrue);
      expect(TxtParser.chapterPattern.hasMatch('三.'), isTrue);
    });

    test('不应匹配普通文本', () {
      expect(TxtParser.chapterPattern.hasMatch('普通段落文本'), isFalse);
      expect(TxtParser.chapterPattern.hasMatch('Hello world'), isFalse);
    });
  });

  group('TxtParser.parse（文件系统集成）', () {
    late Directory tempDir;

    setUp(() async {
      tempDir = await Directory.systemTemp.createTemp('txt_parser_test_');
    });

    tearDown(() async {
      if (await tempDir.exists()) {
        await tempDir.delete(recursive: true);
      }
    });

    test('应从文件名提取书名', () async {
      final file = File('${tempDir.path}/红楼梦.txt');
      await file.writeAsString('第一回 甄士隐梦幻识通灵\n内容。\n\n第二回 贾夫人仙逝\n内容。');

      final result = await TxtParser.parse(file.path);

      expect(result.title, '红楼梦');
    });

    test('应正确解析 UTF-8 文件', () async {
      final file = File('${tempDir.path}/test_book.txt');
      await file.writeAsString('第一章 你好世界\n这是中文内容。\n\n第二章 再见\n结尾。');

      final result = await TxtParser.parse(file.path);

      expect(result.title, 'test_book');
      expect(result.chapters.length, 2);
      expect(result.chapters[0].title, '第一章 你好世界');
    });

    test('文件不存在时应抛出 TxtParseException', () async {
      expect(
        () => TxtParser.parse('${tempDir.path}/nonexistent.txt'),
        throwsA(isA<TxtParseException>()),
      );
    });

    test('空文件应返回空章节列表', () async {
      final file = File('${tempDir.path}/empty.txt');
      await file.writeAsString('');

      final result = await TxtParser.parse(file.path);

      expect(result.title, 'empty');
      expect(result.chapters, isEmpty);
    });

    test('每章 htmlContent 应包含 <p> 标签', () async {
      final file = File('${tempDir.path}/simple.txt');
      await file.writeAsString('一段简单的文本，不需要分章。');

      final result = await TxtParser.parse(file.path);

      expect(result.chapters.length, 1);
      expect(result.chapters[0].htmlContent, contains('<p>'));
    });
  });

  group('TxtParseResult', () {
    test('应正确构造和访问属性', () {
      const result = TxtParseResult(
        title: '测试书籍',
        chapters: [
          TxtChapter(title: '第一章', content: '内容', htmlContent: '<p>内容</p>'),
        ],
      );

      expect(result.title, '测试书籍');
      expect(result.chapters.length, 1);
    });
  });

  group('TxtChapter', () {
    test('应正确构造和访问属性', () {
      const chapter = TxtChapter(
        title: '第一章 开始',
        content: '纯文本内容',
        htmlContent: '<p>纯文本内容</p>',
      );

      expect(chapter.title, '第一章 开始');
      expect(chapter.content, '纯文本内容');
      expect(chapter.htmlContent, '<p>纯文本内容</p>');
    });
  });

  group('TxtParseException', () {
    test('应包含错误信息', () {
      const exception = TxtParseException('测试错误');

      expect(exception.message, '测试错误');
      expect(exception.toString(), 'TxtParseException: 测试错误');
    });
  });
}
