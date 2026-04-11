/// 语境翻译卡片
///
/// BottomSheet 形式展示 AI 语境翻译结果。
/// 加载中显示"AI 正在理解这段话..."，完成后展示原文、译文和语境释义。
/// M3 BottomSheet 圆角（28dp），高度自适应，最大不超过屏幕 40%。
/// 点击"知道了"或外部关闭，不打断阅读。
library;

import 'package:flutter/material.dart';

import '../../../services/ai_service.dart';

/// 翻译卡片加载器 — BottomSheet 内容
///
/// StatefulWidget：在 initState 中调用 AiService 异步加载翻译，
/// 根据加载状态切换 UI（加载态 / 完成态 / 错误态）。
class TranslationCard extends StatefulWidget {
  const TranslationCard({
    super.key,
    required this.selectedText,
    required this.aiService,
    this.chapterContent,
    this.bookTitle,
  });

  /// 用户选中的文本
  final String selectedText;

  /// AI 服务实例
  final AiService aiService;

  /// 章节内容（上下文）
  final String? chapterContent;

  /// 书名
  final String? bookTitle;

  @override
  State<TranslationCard> createState() => _TranslationCardState();
}

class _TranslationCardState extends State<TranslationCard> {
  /// 翻译结果
  TranslationResult? _result;

  /// 是否正在加载
  bool _isLoading = true;

  /// 错误信息
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _loadTranslation();
  }

  /// 调用 AI 服务进行语境翻译
  Future<void> _loadTranslation() async {
    try {
      final result = await widget.aiService.translateInContext(
        selectedText: widget.selectedText,
        surroundingContext: _extractContext(),
        bookTitle: widget.bookTitle,
      );
      if (mounted) {
        setState(() {
          _result = result;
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

  /// 从章节内容中截取选中文本前后约 200 字的上下文
  String? _extractContext() {
    final content = widget.chapterContent;
    if (content == null || content.isEmpty) return null;

    final index = content.indexOf(widget.selectedText);
    if (index < 0) return null;

    final start = (index - 200).clamp(0, content.length);
    final end = (index + widget.selectedText.length + 200).clamp(
      0,
      content.length,
    );
    return content.substring(start, end);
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
            _buildCloseButton(),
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
        Icon(Icons.translate, size: 20, color: colorScheme.primary),
        const SizedBox(width: 8),
        Text(
          '语境翻译',
          style: theme.textTheme.titleMedium?.copyWith(
            color: colorScheme.onSurface,
            fontWeight: FontWeight.w600,
          ),
        ),
        const Spacer(),
        if (_result?.sourceLanguage != null)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
            decoration: BoxDecoration(
              color: colorScheme.secondaryContainer,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(
              _result!.sourceLanguage!,
              style: theme.textTheme.labelSmall?.copyWith(
                color: colorScheme.onSecondaryContainer,
              ),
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
    return _buildResultState(theme, colorScheme);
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
              'AI 正在理解这段话...',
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

  /// 翻译结果展示
  Widget _buildResultState(ThemeData theme, ColorScheme colorScheme) {
    final result = _result!;
    return SingleChildScrollView(
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: colorScheme.surfaceContainerLow,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            // 原文（灰色小字）
            Text(
              result.originalText,
              style: theme.textTheme.bodySmall?.copyWith(
                color: colorScheme.onSurfaceVariant,
                fontStyle: FontStyle.italic,
              ),
            ),
            const SizedBox(height: 12),
            // 译文（主色调，较大字号）
            Text(
              result.translation,
              style: theme.textTheme.bodyLarge?.copyWith(
                color: colorScheme.primary,
                fontWeight: FontWeight.w500,
                height: 1.6,
              ),
            ),
            // 语境释义
            if (result.contextExplanation != null &&
                result.contextExplanation!.isNotEmpty) ...[
              const SizedBox(height: 12),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: colorScheme.primaryContainer.withValues(alpha: 0.3),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  result.contextExplanation!,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: colorScheme.onSurface.withValues(alpha: 0.8),
                    height: 1.5,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  /// 关闭按钮
  Widget _buildCloseButton() {
    return SizedBox(
      width: double.infinity,
      child: FilledButton.tonal(
        onPressed: () => Navigator.of(context).pop(),
        child: const Text('知道了'),
      ),
    );
  }
}
