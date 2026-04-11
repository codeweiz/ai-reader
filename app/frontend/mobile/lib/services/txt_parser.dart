/// TXT 文本解析器
///
/// 将纯文本文件解析为章节结构。
/// 支持中英文常见章节标题模式的自动检测和分章。
/// 无章节标题时按固定字数自动分章。
/// 当前仅支持 UTF-8 编码，后续可扩展 GBK/GB2312。
library;

import 'dart:io';

import 'package:flutter/foundation.dart' show visibleForTesting;
import 'package:path/path.dart' as p;

/// TXT 解析结果
class TxtParseResult {
  const TxtParseResult({required this.title, required this.chapters});

  /// 书名（从文件名提取）
  final String title;

  /// 章节列表
  final List<TxtChapter> chapters;
}

/// TXT 章节
class TxtChapter {
  const TxtChapter({
    required this.title,
    required this.content,
    required this.htmlContent,
  });

  /// 章节标题
  final String title;

  /// 章节纯文本内容（用于字数统计、搜索）
  final String content;

  /// HTML 格式内容（用于阅读器渲染）
  final String htmlContent;
}

/// TXT 解析器
///
/// 核心能力：
/// 1. 读取 UTF-8 文本文件
/// 2. 从文件名提取书名
/// 3. 智能分章（正则匹配常见章节标题模式）
/// 4. 无章节标题时按固定字数分段
/// 5. 纯文本转 HTML（段落包裹为 <p> 标签）
class TxtParser {
  /// 章节标题正则模式
  ///
  /// 匹配常见中英文章节标题：
  /// - "第X章/节/回/篇/卷"（中文数字和阿拉伯数字）
  /// - "Chapter X" / "CHAPTER X"
  /// - "Part X" / "PART X"
  /// - 中文序号 "一、" "二、" "三." 等
  @visibleForTesting
  static final chapterPattern = RegExp(
    r'^(?:'
    r'第[零一二三四五六七八九十百千万\d]+[章节回篇卷]'
    r'|Chapter\s+\d+'
    r'|CHAPTER\s+\d+'
    r'|Part\s+\d+'
    r'|PART\s+\d+'
    r'|[一二三四五六七八九十]+[、.]'
    r')',
    multiLine: true,
  );

  /// 无章节标题时的默认分章字数
  @visibleForTesting
  static const int defaultChapterSize = 4000;

  /// 解析 TXT 文件
  ///
  /// [filePath] TXT 文件的本地路径
  /// 返回 [TxtParseResult] 包含书名和章节列表。
  /// 文件不存在时抛出 [TxtParseException]。
  ///
  /// 当前仅支持 UTF-8 编码。
  /// TODO: 后续扩展 GBK/GB2312 编码检测（尝试 UTF-8 解码，
  /// 出现 replacement character 时改用 GBK）。
  static Future<TxtParseResult> parse(String filePath) async {
    final file = File(filePath);
    if (!await file.exists()) {
      throw TxtParseException('文件不存在: $filePath');
    }

    // 读取文件内容（UTF-8）
    final String text;
    try {
      text = await file.readAsString();
    } catch (e) {
      throw TxtParseException('无法读取文件，可能是编码不支持');
    }

    // 从文件名提取书名（去掉扩展名）
    final title = p.basenameWithoutExtension(filePath);

    // 智能分章
    final chapters = splitChapters(text);

    return TxtParseResult(title: title, chapters: chapters);
  }

  /// 智能分章算法
  ///
  /// 1. 用 [chapterPattern] 匹配章节标题位置
  /// 2. 如果找到匹配，按匹配位置切分章节
  /// 3. 匹配不到时，按固定字数（约 4000 字）分章
  /// 4. 每章内容转为 HTML
  @visibleForTesting
  static List<TxtChapter> splitChapters(String text) {
    if (text.trim().isEmpty) {
      return [];
    }

    final matches = chapterPattern.allMatches(text).toList();

    if (matches.length >= 2) {
      // 找到章节标题 — 按标题位置分章
      return _splitByPattern(text, matches);
    }

    // 没有匹配到足够的章节标题 — 按固定字数分章
    return _splitBySize(text);
  }

  /// 按正则匹配结果分章
  static List<TxtChapter> _splitByPattern(
    String text,
    List<RegExpMatch> matches,
  ) {
    final chapters = <TxtChapter>[];

    // 如果第一个匹配之前有内容，作为"前言"
    if (matches.first.start > 0) {
      final preContent = text.substring(0, matches.first.start).trim();
      if (preContent.isNotEmpty) {
        chapters.add(
          TxtChapter(
            title: '前言',
            content: preContent,
            htmlContent: textToHtml(preContent),
          ),
        );
      }
    }

    // 按匹配位置切分章节
    for (var i = 0; i < matches.length; i++) {
      final start = matches[i].start;
      final end = i + 1 < matches.length ? matches[i + 1].start : text.length;
      final chapterText = text.substring(start, end).trim();

      if (chapterText.isEmpty) continue;

      // 提取章节标题（匹配到的那一行）
      final firstLineEnd = chapterText.indexOf('\n');
      final title = firstLineEnd > 0
          ? chapterText.substring(0, firstLineEnd).trim()
          : chapterText.trim();

      // 章节正文（标题之后的部分）
      final content = firstLineEnd > 0
          ? chapterText.substring(firstLineEnd + 1).trim()
          : '';

      chapters.add(
        TxtChapter(
          title: title,
          content: content.isNotEmpty ? content : chapterText,
          htmlContent: textToHtml(content.isNotEmpty ? content : chapterText),
        ),
      );
    }

    return chapters;
  }

  /// 按固定字数分章
  static List<TxtChapter> _splitBySize(String text) {
    final chapters = <TxtChapter>[];
    final trimmed = text.trim();

    // 短文本直接作为一章
    if (trimmed.length <= defaultChapterSize) {
      chapters.add(
        TxtChapter(
          title: '全文',
          content: trimmed,
          htmlContent: textToHtml(trimmed),
        ),
      );
      return chapters;
    }

    // 按段落边界分章，尽量在段落结尾处切分
    var position = 0;
    var chapterIndex = 1;

    while (position < trimmed.length) {
      var end = position + defaultChapterSize;

      if (end >= trimmed.length) {
        // 剩余文本不足一章
        end = trimmed.length;
      } else {
        // 在目标位置附近寻找段落边界（双换行）
        final searchStart = (end - 500).clamp(position, end);
        final searchEnd = (end + 500).clamp(end, trimmed.length);
        final searchRange = trimmed.substring(searchStart, searchEnd);

        // 找到最近的双换行位置
        final breakIndex = searchRange.indexOf(RegExp(r'\n\s*\n'));
        if (breakIndex >= 0) {
          end = searchStart + breakIndex;
        }
      }

      final chapterContent = trimmed.substring(position, end).trim();
      if (chapterContent.isNotEmpty) {
        chapters.add(
          TxtChapter(
            title: '第 $chapterIndex 节',
            content: chapterContent,
            htmlContent: textToHtml(chapterContent),
          ),
        );
        chapterIndex++;
      }

      position = end;
      // 跳过分隔空行
      while (position < trimmed.length &&
          (trimmed[position] == '\n' ||
              trimmed[position] == '\r' ||
              trimmed[position] == ' ')) {
        position++;
      }
    }

    return chapters;
  }

  /// 纯文本转 HTML
  ///
  /// 将文本按空行分段，每段包裹为 <p> 标签。
  /// HTML 特殊字符自动转义。
  @visibleForTesting
  static String textToHtml(String text) {
    // 先按双换行（段落分隔符）分段
    final paragraphs = text.split(RegExp(r'\n\s*\n'));
    return paragraphs
        .map((p) => p.trim())
        .where((p) => p.isNotEmpty)
        .map((p) {
          // 段落内的单换行转为 <br>
          final escaped = escapeHtml(p);
          final withBr = escaped.replaceAll('\n', '<br>\n');
          return '<p>$withBr</p>';
        })
        .join('\n');
  }

  /// HTML 特殊字符转义
  @visibleForTesting
  static String escapeHtml(String text) {
    return text
        .replaceAll('&', '&amp;')
        .replaceAll('<', '&lt;')
        .replaceAll('>', '&gt;')
        .replaceAll('"', '&quot;');
  }
}

/// TXT 解析异常
class TxtParseException implements Exception {
  const TxtParseException(this.message);

  final String message;

  @override
  String toString() => 'TxtParseException: $message';
}
