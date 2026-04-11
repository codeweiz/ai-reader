/// PDF 阅读器页面
///
/// 使用 pdfrx 渲染本地 PDF 文件，支持缩放、页码跳转。
/// 固定版式文档，独立于 EPUB/TXT 的章节式阅读器。
/// 点击中央切换工具栏显隐，与 EPUB 阅读器保持一致的交互模式。
library;

import 'dart:async';
import 'dart:io';

import 'package:drift/drift.dart' hide Column;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pdfrx/pdfrx.dart';
import 'package:uuid/uuid.dart';

import '../../../database/database.dart';
import '../../../providers/book_provider.dart';
import '../../../providers/database_provider.dart';
import '../../../providers/reader_provider.dart';
import '../../../providers/reading_provider.dart';
import '../widgets/reader_top_bar.dart';

/// UUID 生成器
const _uuid = Uuid();

/// PDF 阅读器 — 固定版式沉浸阅读
///
/// 核心交互：
/// - 双指缩放浏览 PDF 页面
/// - 点击中央区域切换工具栏显隐
/// - 底部滑块跳转页码
/// - 自动保存阅读进度（debounce 2s）
class PdfReaderScreen extends ConsumerStatefulWidget {
  const PdfReaderScreen({super.key, required this.bookId});

  /// 书籍 ID（路由参数）
  final String bookId;

  @override
  ConsumerState<PdfReaderScreen> createState() => _PdfReaderScreenState();
}

class _PdfReaderScreenState extends ConsumerState<PdfReaderScreen> {
  /// PDF 查看器控制器
  late final PdfViewerController _pdfController;

  /// 是否正在加载书籍信息
  bool _isLoading = true;

  /// 加载错误信息
  String? _errorMessage;

  /// 书籍本地文件路径
  String? _filePath;

  /// 当前页码（1-based，与 pdfrx 一致）
  int _currentPage = 1;

  /// 总页数
  int _totalPages = 0;

  /// 工具栏是否可见
  bool _barsVisible = false;

  /// 进度保存 debounce 定时器
  Timer? _progressTimer;

  /// 阅读会话开始时间
  DateTime? _sessionStart;

  /// 初始页码（恢复阅读进度用）
  int _initialPage = 1;

  @override
  void initState() {
    super.initState();
    _pdfController = PdfViewerController();
    _sessionStart = DateTime.now();
    _loadBook();
  }

  @override
  void dispose() {
    _progressTimer?.cancel();
    _saveSessionDuration();
    super.dispose();
  }

  /// 加载书籍信息并恢复阅读进度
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

      // 恢复上次阅读位置
      final progress = await ref.read(
        readingProgressProvider(widget.bookId).future,
      );

      int savedPage = 1;
      if (progress != null && progress.currentChapter > 0) {
        // PDF 进度存储约定：currentChapter = 当前页码（1-based）
        savedPage = progress.currentChapter;
      }

      setState(() {
        _filePath = book.filePath;
        _initialPage = savedPage;
        _currentPage = savedPage;
        _isLoading = false;
      });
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

  /// 页码变化回调
  void _onPageChanged(int pageNumber) {
    if (pageNumber == _currentPage) return;
    setState(() {
      _currentPage = pageNumber;
    });
    _scheduleProgressSave();
  }

  /// 延迟保存阅读进度（debounce 2s）
  void _scheduleProgressSave() {
    _progressTimer?.cancel();
    _progressTimer = Timer(const Duration(seconds: 2), _saveProgress);
  }

  /// 保存当前阅读进度到数据库
  ///
  /// PDF 进度存储约定：
  /// - currentChapter = 当前页码（1-based）
  /// - currentPosition = 当前页 / 总页数（0.0 ~ 1.0）
  Future<void> _saveProgress() async {
    if (_totalPages <= 0) return;

    final position = _totalPages > 0 ? _currentPage / _totalPages : 0.0;
    final dao = ref.read(readingProgressDaoProvider);

    final existing = await dao.getProgressByBookId(widget.bookId);
    if (existing != null) {
      await dao.updatePosition(widget.bookId, _currentPage, position);
    } else {
      final now = DateTime.now();
      await dao.upsertProgress(
        ReadingProgressEntriesCompanion.insert(
          id: _uuid.v4(),
          bookId: widget.bookId,
          currentChapter: Value(_currentPage),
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
    if (seconds < 5) return;

    final dao = ref.read(readingProgressDaoProvider);
    final existing = await dao.getProgressByBookId(widget.bookId);
    if (existing != null) {
      await dao.addReadingTime(widget.bookId, seconds);
    }
  }

  /// 跳转到指定页码
  void _goToPage(int pageNumber) {
    final clamped = pageNumber.clamp(1, _totalPages > 0 ? _totalPages : 1);
    _pdfController.goToPage(pageNumber: clamped);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final bgColor = ref.watch(readerBgColorProvider);
    final bookAsync = ref.watch(bookDetailProvider(widget.bookId));
    final bookTitle = bookAsync.valueOrNull?.title ?? '';

    return Scaffold(
      backgroundColor: bgColor,
      body: _isLoading
          ? _buildLoading(theme, bgColor)
          : _errorMessage != null
          ? _buildError(theme, bgColor)
          : _buildPdfReader(bgColor: bgColor, bookTitle: bookTitle),
    );
  }

  /// 加载中状态
  Widget _buildLoading(ThemeData theme, Color bgColor) {
    final isDarkBg =
        ThemeData.estimateBrightnessForColor(bgColor) == Brightness.dark;
    final textColor = isDarkBg
        ? const Color(0xFFD8D4CF)
        : const Color(0xFF2C2C2C);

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
  Widget _buildError(ThemeData theme, Color bgColor) {
    final isDarkBg =
        ThemeData.estimateBrightnessForColor(bgColor) == Brightness.dark;
    final textColor = isDarkBg
        ? const Color(0xFFD8D4CF)
        : const Color(0xFF2C2C2C);

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.picture_as_pdf_outlined,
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

  /// PDF 阅读器主体
  Widget _buildPdfReader({required Color bgColor, required String bookTitle}) {
    return Stack(
      children: [
        // PDF 渲染区域
        GestureDetector(
          onTap: _toggleBars,
          behavior: HitTestBehavior.translucent,
          child: PdfViewer.file(
            _filePath!,
            controller: _pdfController,
            initialPageNumber: _initialPage,
            params: PdfViewerParams(
              backgroundColor: bgColor,
              maxScale: 5.0,
              onPageChanged: (pageNumber) {
                if (pageNumber != null) {
                  _onPageChanged(pageNumber);
                }
              },
              onDocumentChanged: (document) {
                if (document != null && mounted) {
                  setState(() {
                    _totalPages = document.pages.length;
                  });
                }
              },
            ),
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
          ),
        ),
        // 底栏
        Positioned(
          bottom: 0,
          left: 0,
          right: 0,
          child: _PdfBottomBar(
            currentPage: _currentPage,
            totalPages: _totalPages,
            visible: _barsVisible,
            onPageChanged: _goToPage,
          ),
        ),
      ],
    );
  }
}

/// PDF 阅读器底部栏 — 页码指示 + 滑块跳转
///
/// 与 EPUB 底栏风格一致，但显示页码而非章节。
class _PdfBottomBar extends StatelessWidget {
  const _PdfBottomBar({
    required this.currentPage,
    required this.totalPages,
    required this.visible,
    required this.onPageChanged,
  });

  final int currentPage;
  final int totalPages;
  final bool visible;
  final ValueChanged<int> onPageChanged;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return AnimatedSlide(
      offset: visible ? Offset.zero : const Offset(0, 1),
      duration: const Duration(milliseconds: 200),
      child: AnimatedOpacity(
        opacity: visible ? 1.0 : 0.0,
        duration: const Duration(milliseconds: 200),
        child: Container(
          decoration: BoxDecoration(
            color: colorScheme.surface.withValues(alpha: 0.95),
            border: Border(
              top: BorderSide(
                color: colorScheme.outlineVariant.withValues(alpha: 0.3),
              ),
            ),
          ),
          child: SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // 页码指示器
                  if (totalPages > 0) ...[
                    Padding(
                      padding: const EdgeInsets.only(bottom: 4),
                      child: Text(
                        '第 $currentPage 页 / 共 $totalPages 页',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ),
                  ],
                  // 页码跳转滑块
                  if (totalPages > 1) ...[
                    Row(
                      children: [
                        Text(
                          '1',
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: colorScheme.onSurfaceVariant,
                          ),
                        ),
                        Expanded(
                          child: Slider(
                            value: currentPage.toDouble().clamp(
                              1.0,
                              totalPages.toDouble(),
                            ),
                            min: 1,
                            max: totalPages.toDouble(),
                            divisions: totalPages > 1 ? totalPages - 1 : null,
                            onChanged: (value) {
                              onPageChanged(value.round());
                            },
                          ),
                        ),
                        Text(
                          '$totalPages',
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
