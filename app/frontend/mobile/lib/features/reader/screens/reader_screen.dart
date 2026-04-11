/// 阅读器页面
///
/// EPUB 章节内容渲染 + 手势翻页 + 进度保存。
/// 追求极简沉浸，点击中央切换工具栏显隐。
/// 左右滑动切换章节，进度通过 debounce 写入本地数据库。
library;

import 'dart:async';
import 'dart:io';

import 'package:drift/drift.dart' hide Column;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../../../core/theme/reader_theme.dart';
import '../../../database/database.dart';
import '../../../providers/book_provider.dart';
import '../../../providers/database_provider.dart';
import '../../../providers/reader_provider.dart';
import '../../../providers/reading_provider.dart';
import '../../../providers/service_provider.dart';
import '../../../services/epub_parser.dart';
import '../widgets/chapter_content.dart';
import '../widgets/chapter_drawer.dart';
import '../widgets/reader_bottom_bar.dart';
import '../widgets/reader_settings_sheet.dart';
import '../widgets/reader_top_bar.dart';

/// UUID 生成器
const _uuid = Uuid();

/// 阅读器 — 沉浸式阅读体验
///
/// 核心交互：
/// - 左右滑动切换章节
/// - 点击中央区域切换工具栏显隐
/// - 自动保存阅读进度（debounce 2s）
/// - 目录侧边栏跳转章节
/// - 设置面板调节字号/行高/背景色
class ReaderScreen extends ConsumerStatefulWidget {
  const ReaderScreen({super.key, required this.bookId});

  /// 书籍 ID（路由参数）
  final String bookId;

  @override
  ConsumerState<ReaderScreen> createState() => _ReaderScreenState();
}

class _ReaderScreenState extends ConsumerState<ReaderScreen> {
  /// EPUB 章节内容（解析后缓存）
  List<EpubChapter>? _chapters;

  /// 是否正在加载
  bool _isLoading = true;

  /// 加载错误信息
  String? _errorMessage;

  /// 翻页控制器
  late PageController _pageController;

  /// 当前章节索引
  int _currentChapter = 0;

  /// 工具栏是否可见
  bool _barsVisible = false;

  /// 进度保存 debounce 定时器
  Timer? _progressTimer;

  /// 阅读会话开始时间（用于计算阅读时长）
  DateTime? _sessionStart;

  /// Drawer 的 GlobalKey
  final _scaffoldKey = GlobalKey<ScaffoldState>();

  /// 当前章节是否有书签
  bool _isCurrentChapterBookmarked = false;

  @override
  void initState() {
    super.initState();
    _pageController = PageController();
    _sessionStart = DateTime.now();
    _loadBook();
  }

  @override
  void dispose() {
    _progressTimer?.cancel();
    _saveSessionDuration();
    _pageController.dispose();
    super.dispose();
  }

  /// 加载书籍并解析 EPUB 内容
  Future<void> _loadBook() async {
    try {
      final book = await ref.read(bookDetailProvider(widget.bookId).future);
      if (book == null) {
        setState(() {
          _isLoading = false;
          _errorMessage = '这本书似乎不在书架上了';
        });
        return;
      }

      // 检查文件是否存在
      final file = File(book.filePath);
      if (!await file.exists()) {
        setState(() {
          _isLoading = false;
          _errorMessage = '书籍文件丢失了，可能需要重新导入';
        });
        return;
      }

      // 解析 EPUB
      final result = await EpubParser.parse(book.filePath);
      if (result.chapters.isEmpty) {
        setState(() {
          _isLoading = false;
          _errorMessage = '这本书似乎没有内容';
        });
        return;
      }

      // 恢复上次阅读位置
      final progress = await ref.read(
        readingProgressProvider(widget.bookId).future,
      );
      final resumeChapter = progress?.currentChapter ?? 0;
      final safeChapter = resumeChapter.clamp(0, result.chapters.length - 1);

      setState(() {
        _chapters = result.chapters;
        _currentChapter = safeChapter;
        _isLoading = false;
      });

      // 跳转到上次阅读的章节
      if (safeChapter > 0) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (_pageController.hasClients) {
            _pageController.jumpToPage(safeChapter);
          }
        });
      }
    } catch (e) {
      setState(() {
        _isLoading = false;
        _errorMessage = '打开书籍时出了点问题，再试一次吧';
      });
    }
  }

  /// 切换工具栏可见性
  void _toggleBars() {
    setState(() {
      _barsVisible = !_barsVisible;
    });
  }

  /// 切换当前章节的书签
  Future<void> _toggleBookmark() async {
    final dao = ref.read(bookmarkDaoProvider);
    final existing = await dao.getBookmarksByBookId(widget.bookId);
    final current = existing
        .where((b) => b.chapterIndex == _currentChapter)
        .toList();

    if (current.isNotEmpty) {
      await dao.hardDeleteById(current.first.id);
    } else {
      final now = DateTime.now();
      await dao.upsert(
        BookmarksCompanion.insert(
          id: const Uuid().v4(),
          bookId: widget.bookId,
          chapterIndex: Value(_currentChapter),
          position: 0.0,
          title: Value(_chapters?[_currentChapter].title),
          createdAt: now,
          updatedAt: now,
        ),
      );
    }
    await _checkBookmarkStatus();
  }

  /// 检查当前章节是否有书签
  Future<void> _checkBookmarkStatus() async {
    final dao = ref.read(bookmarkDaoProvider);
    final bookmarks = await dao.getBookmarksByBookId(widget.bookId);
    final isBookmarked = bookmarks.any(
      (b) => b.chapterIndex == _currentChapter,
    );
    if (mounted) {
      setState(() {
        _isCurrentChapterBookmarked = isBookmarked;
      });
    }
  }

  /// 章节翻页回调
  void _onPageChanged(int index) {
    setState(() {
      _currentChapter = index;
    });
    _scheduleProgressSave();
    _checkBookmarkStatus();
  }

  /// 跳转到指定章节
  void _jumpToChapter(int index) {
    if (_pageController.hasClients) {
      _pageController.animateToPage(
        index,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeInOut,
      );
    }
  }

  /// 延迟保存阅读进度（debounce 2s）
  void _scheduleProgressSave() {
    _progressTimer?.cancel();
    _progressTimer = Timer(const Duration(seconds: 2), _saveProgress);
  }

  /// 保存当前阅读进度到数据库
  Future<void> _saveProgress() async {
    final chapters = _chapters;
    if (chapters == null || chapters.isEmpty) return;

    final position = _currentChapter / chapters.length;
    final dao = ref.read(readingProgressDaoProvider);

    // 检查是否已有进度记录
    final existing = await dao.getProgressByBookId(widget.bookId);
    if (existing != null) {
      await dao.updatePosition(widget.bookId, _currentChapter, position);
    } else {
      // 首次阅读，创建进度记录
      final now = DateTime.now();
      await dao.upsertProgress(
        ReadingProgressEntriesCompanion.insert(
          id: _uuid.v4(),
          bookId: widget.bookId,
          currentChapter: Value(_currentChapter),
          currentPosition: Value(position),
          lastReadAt: now,
          createdAt: now,
          updatedAt: now,
        ),
      );
    }
  }

  /// 保存阅读会话时长
  Future<void> _saveSessionDuration() async {
    if (_sessionStart == null) return;
    final seconds = DateTime.now().difference(_sessionStart!).inSeconds;
    if (seconds < 5) return; // 太短的会话不记录

    final dao = ref.read(readingProgressDaoProvider);
    final existing = await dao.getProgressByBookId(widget.bookId);
    if (existing != null) {
      await dao.addReadingTime(widget.bookId, seconds);
    }
  }

  /// 打开设置面板
  void _openSettings() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (context) => Consumer(
        builder: (context, ref, _) {
          final fontSize = ref.watch(readerFontSizeProvider);
          final lineHeight = ref.watch(readerLineHeightProvider);
          final bgColor = ref.watch(readerBgColorProvider);

          return ReaderSettingsSheet(
            fontSize: fontSize,
            lineHeight: lineHeight,
            bgColor: bgColor,
            onFontSizeChanged: (v) =>
                ref.read(readerFontSizeProvider.notifier).state = v,
            onLineHeightChanged: (v) =>
                ref.read(readerLineHeightProvider.notifier).state = v,
            onBgColorChanged: (v) =>
                ref.read(readerBgColorProvider.notifier).state = v,
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final readerTheme = theme.extension<ReaderTheme>();
    final bgColor = ref.watch(readerBgColorProvider);
    final fontSize = ref.watch(readerFontSizeProvider);
    final lineHeight = ref.watch(readerLineHeightProvider);

    // 根据背景色计算文字颜色
    final isDarkBg =
        ThemeData.estimateBrightnessForColor(bgColor) == Brightness.dark;
    final textColor = isDarkBg
        ? const Color(0xFFD8D4CF)
        : const Color(0xFF2C2C2C);

    final chaptersAsync = ref.watch(bookChaptersProvider(widget.bookId));
    final bookAsync = ref.watch(bookDetailProvider(widget.bookId));
    final bookTitle = bookAsync.valueOrNull?.title ?? '';
    final dbChapters = chaptersAsync.valueOrNull ?? [];

    return Scaffold(
      key: _scaffoldKey,
      backgroundColor: bgColor,
      endDrawer: dbChapters.isNotEmpty
          ? ChapterDrawer(
              chapters: dbChapters,
              currentChapter: _currentChapter,
              onChapterSelected: _jumpToChapter,
            )
          : null,
      body: _isLoading
          ? _buildLoading(theme, bgColor, textColor)
          : _errorMessage != null
          ? _buildError(theme, bgColor, textColor)
          : _buildReader(
              bgColor: bgColor,
              textColor: textColor,
              fontSize: fontSize,
              lineHeight: lineHeight,
              bookTitle: bookTitle,
              dbChapters: dbChapters,
            ),
    );
  }

  /// 加载中状态
  Widget _buildLoading(ThemeData theme, Color bgColor, Color textColor) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const CircularProgressIndicator(),
          const SizedBox(height: 16),
          Text(
            '别急，我在认真读',
            style: theme.textTheme.bodyMedium?.copyWith(
              color: textColor.withValues(alpha: 0.6),
            ),
          ),
        ],
      ),
    );
  }

  /// 错误状态
  Widget _buildError(ThemeData theme, Color bgColor, Color textColor) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.menu_book_outlined,
              size: 64,
              color: textColor.withValues(alpha: 0.3),
            ),
            const SizedBox(height: 16),
            Text(
              _errorMessage!,
              style: theme.textTheme.bodyLarge?.copyWith(color: textColor),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 24),
            FilledButton.tonal(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('返回书架'),
            ),
          ],
        ),
      ),
    );
  }

  /// 阅读器主体
  Widget _buildReader({
    required Color bgColor,
    required Color textColor,
    required double fontSize,
    required double lineHeight,
    required String bookTitle,
    required List<BookChapterEntry> dbChapters,
  }) {
    final chapters = _chapters!;

    return Stack(
      children: [
        // 章节内容 — PageView 翻页
        GestureDetector(
          onTap: _toggleBars,
          child: PageView.builder(
            controller: _pageController,
            onPageChanged: _onPageChanged,
            itemCount: chapters.length,
            itemBuilder: (context, index) {
              final chapter = chapters[index];
              return ChapterContent(
                title: chapter.title,
                content: chapter.content,
                fontSize: fontSize,
                lineHeight: lineHeight,
                textColor: textColor,
              );
            },
          ),
        ),
        // 顶栏
        Positioned(
          top: 0,
          left: 0,
          right: 0,
          child: ReaderTopBar(
            title: bookTitle,
            visible: _barsVisible,
            onBack: () => Navigator.of(context).pop(),
            isBookmarked: _isCurrentChapterBookmarked,
            onToggleBookmark: _toggleBookmark,
          ),
        ),
        // 底栏
        Positioned(
          bottom: 0,
          left: 0,
          right: 0,
          child: ReaderBottomBar(
            currentChapter: _currentChapter,
            totalChapters: chapters.length,
            visible: _barsVisible,
            onOpenChapterDrawer: () {
              _scaffoldKey.currentState?.openEndDrawer();
            },
            onOpenSettings: _openSettings,
            onChapterChanged: _jumpToChapter,
          ),
        ),
      ],
    );
  }
}
