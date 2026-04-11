/// 章节总结面板
///
/// BottomSheet 形式展示 AI 生成的章节总结。
/// 加载中显示温暖的等待文案，完成后显示 Markdown 格式的总结。
/// M3 BottomSheet 圆角（28dp），最大高度不超过屏幕 60%。
library;

import 'package:flutter/material.dart';

import '../../../services/ai_service.dart';

/// 章节总结加载器 — BottomSheet 内容
///
/// StatefulWidget：在 initState 中调用 AiService 异步加载总结，
/// 根据加载状态切换 UI（加载态 / 完成态 / 错误态）。
class ChapterSummarySheet extends StatefulWidget {
  const ChapterSummarySheet({
    super.key,
    required this.chapterTitle,
    required this.chapterContent,
    required this.bookTitle,
    required this.aiService,
  });

  /// 章节标题
  final String chapterTitle;

  /// 章节纯文本内容
  final String chapterContent;

  /// 书名（上下文信息）
  final String bookTitle;

  /// AI 服务实例
  final AiService aiService;

  @override
  State<ChapterSummarySheet> createState() => _ChapterSummarySheetState();
}

class _ChapterSummarySheetState extends State<ChapterSummarySheet> {
  /// 总结文本
  String? _summary;

  /// 是否正在加载
  bool _isLoading = true;

  /// 错误信息
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _loadSummary();
  }

  /// 调用 AI 服务生成总结
  Future<void> _loadSummary() async {
    try {
      final result = await widget.aiService.summarizeChapter(
        chapterTitle: widget.chapterTitle,
        chapterContent: widget.chapterContent,
        bookTitle: widget.bookTitle,
      );
      if (mounted) {
        setState(() {
          _summary = result;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _errorMessage = 'AI 走神了，马上回来';
          _isLoading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return ConstrainedBox(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.6,
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: 12),
            // 拖拽手柄
            _buildDragHandle(colorScheme),
            const SizedBox(height: 16),
            // 标题行
            _buildHeader(theme, colorScheme),
            const SizedBox(height: 16),
            // 内容区域
            Flexible(child: _buildContent(theme, colorScheme)),
            const SizedBox(height: 16),
            // 关闭按钮
            _buildCloseButton(colorScheme),
            SizedBox(height: MediaQuery.of(context).padding.bottom + 16),
          ],
        ),
      ),
    );
  }

  /// 拖拽手柄
  Widget _buildDragHandle(ColorScheme colorScheme) {
    return Center(
      child: Container(
        width: 32,
        height: 4,
        decoration: BoxDecoration(
          color: colorScheme.onSurfaceVariant.withValues(alpha: 0.4),
          borderRadius: BorderRadius.circular(2),
        ),
      ),
    );
  }

  /// 标题行
  Widget _buildHeader(ThemeData theme, ColorScheme colorScheme) {
    return Row(
      children: [
        Icon(Icons.auto_awesome, size: 20, color: colorScheme.primary),
        const SizedBox(width: 8),
        Text(
          '章节要点',
          style: theme.textTheme.titleMedium?.copyWith(
            color: colorScheme.onSurface,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }

  /// 内容区域 — 根据状态切换
  Widget _buildContent(ThemeData theme, ColorScheme colorScheme) {
    if (_isLoading) {
      return _buildLoadingState(theme, colorScheme);
    }
    if (_errorMessage != null) {
      return _buildErrorState(theme, colorScheme);
    }
    return _buildSummaryState(theme, colorScheme);
  }

  /// 加载中状态
  Widget _buildLoadingState(ThemeData theme, ColorScheme colorScheme) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              width: 28,
              height: 28,
              child: CircularProgressIndicator(
                strokeWidth: 2.5,
                color: colorScheme.primary,
              ),
            ),
            const SizedBox(height: 16),
            Text(
              'AI 正在认真读这一章...',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// 错误状态
  Widget _buildErrorState(ThemeData theme, ColorScheme colorScheme) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.cloud_off_rounded,
              size: 40,
              color: colorScheme.onSurfaceVariant.withValues(alpha: 0.5),
            ),
            const SizedBox(height: 12),
            Text(
              _errorMessage!,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: colorScheme.onSurfaceVariant,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  /// 总结内容展示
  Widget _buildSummaryState(ThemeData theme, ColorScheme colorScheme) {
    return SingleChildScrollView(
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: colorScheme.surfaceContainerLow,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Text(
          _summary!,
          style: theme.textTheme.bodyMedium?.copyWith(
            color: colorScheme.onSurface,
            height: 1.6,
          ),
        ),
      ),
    );
  }

  /// 关闭按钮
  Widget _buildCloseButton(ColorScheme colorScheme) {
    return SizedBox(
      width: double.infinity,
      child: FilledButton.tonal(
        onPressed: () => Navigator.of(context).pop(),
        child: const Text('知道了'),
      ),
    );
  }
}
