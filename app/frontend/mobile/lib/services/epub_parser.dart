/// EPUB 解析工具类
///
/// 解压 EPUB 文件（本质是 ZIP），解析 OPF 元数据和 NCX/NAV 目录。
/// 提取书籍元数据、封面图、章节列表及章节纯文本内容。
/// 不依赖第三方 EPUB 库，使用 archive + xml 手动解析，更可控。
library;

import 'dart:io';

import 'package:archive/archive.dart';
import 'package:flutter/foundation.dart' show visibleForTesting;
import 'package:path/path.dart' as p;
import 'package:xml/xml.dart';

/// EPUB 解析结果
class EpubParseResult {
  const EpubParseResult({
    required this.title,
    this.author,
    this.language,
    this.description,
    this.publisher,
    this.coverData,
    required this.chapters,
  });

  /// 书名
  final String title;

  /// 作者
  final String? author;

  /// 语言
  final String? language;

  /// 描述
  final String? description;

  /// 出版社
  final String? publisher;

  /// 封面图原始数据
  final List<int>? coverData;

  /// 章节列表
  final List<EpubChapter> chapters;
}

/// EPUB 章节
class EpubChapter {
  const EpubChapter({
    required this.title,
    required this.content,
    required this.htmlContent,
    this.href,
  });

  /// 章节标题
  final String title;

  /// 章节纯文本内容（用于字数统计、搜索）
  final String content;

  /// 清理后的 HTML 内容（用于富文本渲染）
  final String htmlContent;

  /// EPUB 内部引用路径
  final String? href;
}

/// EPUB 解析器
///
/// 将 EPUB 文件解析为结构化数据（元数据 + 章节列表）。
/// EPUB 本质是 ZIP 压缩包，内部包含 OPF 元数据文件和 XHTML 内容文件。
class EpubParser {
  /// 解析 EPUB 文件
  ///
  /// [filePath] EPUB 文件的本地路径
  /// 返回 [EpubParseResult] 包含元数据和章节
  /// 文件不存在或格式不合法时抛出异常
  static Future<EpubParseResult> parse(
    String filePath, {
    String? imageBaseDir,
  }) async {
    final file = File(filePath);
    if (!await file.exists()) {
      throw EpubParseException('文件不存在: $filePath');
    }

    final bytes = await file.readAsBytes();
    final Archive archive;
    try {
      archive = ZipDecoder().decodeBytes(bytes);
    } catch (e) {
      throw EpubParseException('无法解压 EPUB 文件，格式可能损坏');
    }

    // 1. 定位 OPF 文件路径（通过 META-INF/container.xml）
    final opfPath = _findOpfPath(archive);
    if (opfPath == null) {
      throw EpubParseException('找不到 OPF 元数据文件，不是有效的 EPUB');
    }

    // 2. 解析 OPF 获取元数据 + spine 顺序
    final opfContent = _readArchiveFile(archive, opfPath);
    if (opfContent == null) {
      throw EpubParseException('无法读取 OPF 文件');
    }

    final opfDir = p.dirname(opfPath);
    final opfDoc = XmlDocument.parse(opfContent);
    final metadata = _parseMetadata(opfDoc);
    final manifest = _parseManifest(opfDoc, opfDir);
    final spineOrder = _parseSpine(opfDoc);

    // 3. 提取封面图
    final coverData = _extractCover(archive, opfDoc, manifest, opfDir);

    // 4. 按 spine 顺序提取章节内容
    final chapters = _extractChapters(
      archive,
      manifest,
      spineOrder,
      imageBaseDir: imageBaseDir,
    );

    return EpubParseResult(
      title: metadata['title'] ?? '未知书名',
      author: metadata['author'],
      language: metadata['language'],
      description: metadata['description'],
      publisher: metadata['publisher'],
      coverData: coverData,
      chapters: chapters,
    );
  }

  /// 从 META-INF/container.xml 定位 OPF 文件路径
  static String? _findOpfPath(Archive archive) {
    final containerContent = _readArchiveFile(
      archive,
      'META-INF/container.xml',
    );
    if (containerContent == null) return null;

    try {
      final doc = XmlDocument.parse(containerContent);
      final rootfile = doc.findAllElements('rootfile').firstOrNull;
      return rootfile?.getAttribute('full-path');
    } catch (_) {
      return null;
    }
  }

  /// 解析 OPF 元数据（dc:title, dc:creator 等）
  static Map<String, String> _parseMetadata(XmlDocument opfDoc) {
    final result = <String, String>{};

    for (final element in opfDoc.findAllElements('*')) {
      final localName = element.name.local;
      final text = element.innerText.trim();
      if (text.isEmpty) continue;

      switch (localName) {
        case 'title':
          result['title'] ??= text;
        case 'creator':
          result['author'] ??= text;
        case 'language':
          result['language'] ??= text;
        case 'description':
          result['description'] ??= text;
        case 'publisher':
          result['publisher'] ??= text;
      }
    }

    return result;
  }

  /// 解析 OPF manifest — id → {href, mediaType}
  static Map<String, _ManifestItem> _parseManifest(
    XmlDocument opfDoc,
    String opfDir,
  ) {
    final items = <String, _ManifestItem>{};

    for (final item in opfDoc.findAllElements('item')) {
      final id = item.getAttribute('id');
      final href = item.getAttribute('href');
      final mediaType = item.getAttribute('media-type');
      if (id != null && href != null) {
        final fullPath = opfDir.isEmpty ? href : '$opfDir/$href';
        items[id] = _ManifestItem(href: fullPath, mediaType: mediaType ?? '');
      }
    }

    return items;
  }

  /// 解析 OPF spine — 按阅读顺序排列的 itemref idref 列表
  static List<String> _parseSpine(XmlDocument opfDoc) {
    return opfDoc
        .findAllElements('itemref')
        .map((e) => e.getAttribute('idref'))
        .whereType<String>()
        .toList();
  }

  /// 提取封面图数据
  static List<int>? _extractCover(
    Archive archive,
    XmlDocument opfDoc,
    Map<String, _ManifestItem> manifest,
    String opfDir,
  ) {
    // 策略 1: meta name="cover" content="cover-image-id"
    String? coverId;
    for (final meta in opfDoc.findAllElements('meta')) {
      if (meta.getAttribute('name') == 'cover') {
        coverId = meta.getAttribute('content');
        break;
      }
    }

    if (coverId != null && manifest.containsKey(coverId)) {
      final coverPath = manifest[coverId]!.href;
      final data = _readArchiveFileBytes(archive, coverPath);
      if (data != null) return data;
    }

    // 策略 2: manifest 中 properties="cover-image" 的项
    for (final item in opfDoc.findAllElements('item')) {
      final properties = item.getAttribute('properties') ?? '';
      if (properties.contains('cover-image')) {
        final href = item.getAttribute('href');
        if (href != null) {
          final fullPath = opfDir.isEmpty ? href : '$opfDir/$href';
          final data = _readArchiveFileBytes(archive, fullPath);
          if (data != null) return data;
        }
      }
    }

    // 策略 3: 查找常见封面文件名
    for (final name in ['cover.jpg', 'cover.jpeg', 'cover.png']) {
      for (final file in archive.files) {
        if (file.name.toLowerCase().endsWith(name)) {
          return file.content as List<int>?;
        }
      }
    }

    return null;
  }

  /// 按 spine 顺序提取章节
  static List<EpubChapter> _extractChapters(
    Archive archive,
    Map<String, _ManifestItem> manifest,
    List<String> spineOrder, {
    String? imageBaseDir,
  }) {
    final chapters = <EpubChapter>[];

    for (final idref in spineOrder) {
      final item = manifest[idref];
      if (item == null) continue;
      if (!item.mediaType.contains('html') && !item.mediaType.contains('xml')) {
        continue;
      }

      final rawContent = _readArchiveFile(archive, item.href);
      if (rawContent == null || rawContent.trim().isEmpty) continue;

      final plainText = _htmlToPlainText(rawContent);
      if (plainText.trim().isEmpty) continue;

      var cleanedHtml = cleanHtml(rawContent);
      if (imageBaseDir != null) {
        cleanedHtml = rewriteImagePaths(cleanedHtml, item.href, imageBaseDir);
      }

      final title =
          _extractChapterTitle(rawContent) ?? '第 ${chapters.length + 1} 章';

      chapters.add(
        EpubChapter(
          title: title,
          content: plainText,
          htmlContent: cleanedHtml,
          href: item.href,
        ),
      );
    }

    return chapters;
  }

  /// 清理 XHTML — 提取 body 内容、移除 script/style，保留格式标签
  @visibleForTesting
  static String cleanHtml(String xhtml) {
    var html = xhtml.replaceAll(
      RegExp(
        r'<(style|script)[^>]*>.*?</\1>',
        caseSensitive: false,
        dotAll: true,
      ),
      '',
    );
    final bodyMatch = RegExp(
      r'<body[^>]*>(.*)</body>',
      caseSensitive: false,
      dotAll: true,
    ).firstMatch(html);
    if (bodyMatch != null) html = bodyMatch.group(1)!;
    return html.trim();
  }

  /// 将 HTML 中的相对图片路径重写为绝对本地路径
  @visibleForTesting
  static String rewriteImagePaths(
    String html,
    String chapterHref,
    String imageBaseDir,
  ) {
    return html.replaceAllMapped(
      RegExp(
        r"""(<img[^>]+src\s*=\s*["'])([^"']+)(["'])""",
        caseSensitive: false,
      ),
      (match) {
        final prefix = match.group(1)!;
        final src = match.group(2)!;
        final suffix = match.group(3)!;
        if (src.startsWith('http') || src.startsWith('file:'))
          return match.group(0)!;
        final chapterDir = p.dirname(chapterHref);
        final resolvedPath = p.normalize(p.join(chapterDir, src));
        return '${prefix}file://${p.join(imageBaseDir, resolvedPath)}$suffix';
      },
    );
  }

  /// 从 EPUB 中提取所有图片文件到指定目录
  static Future<void> extractImages(String epubPath, String outputDir) async {
    final bytes = await File(epubPath).readAsBytes();
    final archive = ZipDecoder().decodeBytes(bytes);
    final imageExts = {'.jpg', '.jpeg', '.png', '.gif', '.svg', '.webp'};
    for (final file in archive.files) {
      if (!file.isFile) continue;
      if (!imageExts.contains(p.extension(file.name).toLowerCase())) continue;
      final outputFile = File(p.join(outputDir, file.name));
      await outputFile.parent.create(recursive: true);
      await outputFile.writeAsBytes(file.content as List<int>);
    }
  }

  /// 从 XHTML 中提取章节标题（h1~h3 标签内容）
  static String? _extractChapterTitle(String html) {
    try {
      final doc = XmlDocument.parse(html);
      for (final tag in ['h1', 'h2', 'h3', 'title']) {
        final elements = doc.findAllElements(tag);
        for (final element in elements) {
          final text = element.innerText.trim();
          if (text.isNotEmpty && text.length < 100) {
            return text;
          }
        }
      }
    } catch (_) {
      // XHTML 解析失败时用正则兜底
      final match = RegExp(
        r'<h[1-3][^>]*>(.*?)</h[1-3]>',
        caseSensitive: false,
        dotAll: true,
      ).firstMatch(html);
      if (match != null) {
        final text = _stripTags(match.group(1) ?? '').trim();
        if (text.isNotEmpty && text.length < 100) return text;
      }
    }
    return null;
  }

  /// HTML/XHTML 转纯文本
  static String _htmlToPlainText(String html) {
    // 移除 style 和 script 标签及其内容
    var text = html.replaceAll(
      RegExp(
        r'<(style|script)[^>]*>.*?</\1>',
        caseSensitive: false,
        dotAll: true,
      ),
      '',
    );
    // 块级标签转换行
    text = text.replaceAll(RegExp(r'<br\s*/?\s*>', caseSensitive: false), '\n');
    text = text.replaceAll(
      RegExp(r'</?(p|div|h[1-6]|li|tr|blockquote)[^>]*>', caseSensitive: false),
      '\n',
    );
    // 移除所有剩余标签
    text = _stripTags(text);
    // 解码常见 HTML 实体
    text = _decodeEntities(text);
    // 清理多余空行
    text = text.replaceAll(RegExp(r'\n{3,}'), '\n\n');
    return text.trim();
  }

  /// 移除所有 HTML 标签
  static String _stripTags(String html) {
    return html.replaceAll(RegExp(r'<[^>]*>'), '');
  }

  /// 解码常见 HTML 实体
  static String _decodeEntities(String text) {
    return text
        .replaceAll('&amp;', '&')
        .replaceAll('&lt;', '<')
        .replaceAll('&gt;', '>')
        .replaceAll('&quot;', '"')
        .replaceAll('&apos;', "'")
        .replaceAll('&#39;', "'")
        .replaceAll('&nbsp;', ' ')
        .replaceAll('&#160;', ' ');
  }

  /// 读取 ZIP 内文件内容（文本）
  static String? _readArchiveFile(Archive archive, String path) {
    // 尝试精确匹配和不区分大小写匹配
    final normalizedPath = _normalizePath(path);
    for (final file in archive.files) {
      if (_normalizePath(file.name) == normalizedPath) {
        final content = file.content;
        if (content is List<int>) {
          return String.fromCharCodes(content);
        }
      }
    }
    return null;
  }

  /// 读取 ZIP 内文件内容（字节）
  static List<int>? _readArchiveFileBytes(Archive archive, String path) {
    final normalizedPath = _normalizePath(path);
    for (final file in archive.files) {
      if (_normalizePath(file.name) == normalizedPath) {
        return file.content as List<int>?;
      }
    }
    return null;
  }

  /// 规范化路径（移除前导斜杠，统一分隔符）
  static String _normalizePath(String path) {
    return path.replaceAll('\\', '/').replaceAll(RegExp(r'^/+'), '');
  }
}

/// manifest 项
class _ManifestItem {
  const _ManifestItem({required this.href, required this.mediaType});

  final String href;
  final String mediaType;
}

/// EPUB 解析异常
class EpubParseException implements Exception {
  const EpubParseException(this.message);

  final String message;

  @override
  String toString() => 'EpubParseException: $message';
}
