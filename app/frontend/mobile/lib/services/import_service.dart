/// 书籍导入服务
///
/// 编排文件选择 → EPUB 解析 → 封面保存 → 数据库入库的完整流程。
/// 所有操作在本地完成，无需网络。
library;

import 'dart:io';

import 'package:drift/drift.dart';
import 'package:file_picker/file_picker.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:uuid/uuid.dart';

import '../database/daos/book_dao.dart';
import '../database/daos/book_chapter_dao.dart';
import '../database/database.dart';
import 'epub_parser.dart';

/// UUID 生成器
const _uuid = Uuid();

/// 导入结果
class ImportResult {
  const ImportResult({required this.bookId, required this.title});

  /// 导入的书籍 ID
  final String bookId;

  /// 书名
  final String title;
}

/// 书籍导入服务
///
/// 封装从文件选择到入库的完整流程。
/// 导入过程：
/// 1. 用户选择 .epub 文件
/// 2. 复制文件到 App 文档目录
/// 3. 解析 EPUB 提取元数据、封面、章节
/// 4. 写入 Drift 数据库
class ImportService {
  ImportService({
    required BookDao bookDao,
    required BookChapterDao bookChapterDao,
  }) : _bookDao = bookDao,
       _bookChapterDao = bookChapterDao;

  final BookDao _bookDao;
  final BookChapterDao _bookChapterDao;

  /// 选择并导入一本 EPUB 书籍
  ///
  /// 返回 [ImportResult]，如果用户取消选择返回 null。
  /// 导入失败时抛出 [ImportException]。
  Future<ImportResult?> pickAndImport() async {
    // 1. 文件选择
    final result = await FilePicker.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['epub'],
      allowMultiple: false,
    );

    if (result == null || result.files.isEmpty) {
      return null; // 用户取消
    }

    final pickedFile = result.files.first;
    final sourcePath = pickedFile.path;
    if (sourcePath == null) {
      throw const ImportException('无法获取文件路径');
    }

    return importFromPath(sourcePath);
  }

  /// 从指定路径导入 EPUB 文件
  ///
  /// 用于跳过文件选择器直接导入（如从分享菜单接收文件）。
  Future<ImportResult> importFromPath(String sourcePath) async {
    // 1. 复制文件到应用文档目录
    final appDir = await getApplicationDocumentsDirectory();
    final booksDir = Directory(p.join(appDir.path, 'books'));
    if (!await booksDir.exists()) {
      await booksDir.create(recursive: true);
    }

    final bookId = _uuid.v4();
    final extension = p.extension(sourcePath);
    final destPath = p.join(booksDir.path, '$bookId$extension');
    final sourceFile = File(sourcePath);

    if (!await sourceFile.exists()) {
      throw const ImportException('源文件不存在');
    }

    await sourceFile.copy(destPath);

    // 2. 解析 EPUB
    final EpubParseResult parseResult;
    try {
      parseResult = await EpubParser.parse(destPath);
    } catch (e) {
      // 解析失败时清理已复制的文件
      await File(destPath).delete().catchError((_) {});
      if (e is EpubParseException) {
        throw ImportException(e.message);
      }
      throw const ImportException('解析失败，这本书的格式可能不太常见');
    }

    // 3. 保存封面图
    String? coverPath;
    if (parseResult.coverData != null) {
      coverPath = p.join(booksDir.path, '${bookId}_cover.jpg');
      await File(coverPath).writeAsBytes(parseResult.coverData!);
    }

    // 4. 获取文件大小
    final fileSize = await File(destPath).length();

    // 5. 写入数据库
    final now = DateTime.now();
    final bookCompanion = BooksCompanion.insert(
      id: bookId,
      title: parseResult.title,
      author: Value(parseResult.author),
      coverUrl: Value(coverPath),
      format: 'epub',
      language: Value(parseResult.language),
      filePath: destPath,
      fileSize: Value(fileSize),
      description: Value(parseResult.description),
      publisher: Value(parseResult.publisher),
      totalChapters: Value(parseResult.chapters.length),
      createdAt: now,
      updatedAt: now,
    );

    final chapterCompanions = <BookChaptersCompanion>[];
    for (var i = 0; i < parseResult.chapters.length; i++) {
      final chapter = parseResult.chapters[i];
      chapterCompanions.add(
        BookChaptersCompanion.insert(
          id: _uuid.v4(),
          bookId: bookId,
          chapterIndex: i,
          title: chapter.title,
          wordCount: Value(chapter.content.length),
          contentRef: Value(chapter.href),
          createdAt: now,
          updatedAt: now,
        ),
      );
    }

    await _bookDao.upsert(bookCompanion);
    if (chapterCompanions.isNotEmpty) {
      await _bookChapterDao.insertChapters(chapterCompanions);
    }

    return ImportResult(bookId: bookId, title: parseResult.title);
  }
}

/// 导入异常
class ImportException implements Exception {
  const ImportException(this.message);

  final String message;

  @override
  String toString() => 'ImportException: $message';
}
