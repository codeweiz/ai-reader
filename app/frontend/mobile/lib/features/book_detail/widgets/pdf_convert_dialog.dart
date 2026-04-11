/// PDF 转 EPUB 进度对话框
///
/// 显示逐页转换进度，完成后提示用户。
/// AlertDialog + LinearProgressIndicator 展示实时状态。
library;

import 'package:flutter/material.dart';

import '../../../services/ai_service.dart';

/// PDF 转 EPUB 进度对话框 — 自动开始转换，展示进度和情感化文案
class PdfConvertDialog extends StatefulWidget {
  const PdfConvertDialog({
    super.key,
    required this.bookId,
    required this.pdfPath,
    required this.totalPages,
    required this.aiService,
  });

  /// 书籍 ID
  final String bookId;

  /// PDF 文件本地路径
  final String pdfPath;

  /// PDF 总页数
  final int totalPages;

  /// AI 服务实例
  final AiService aiService;

  @override
  State<PdfConvertDialog> createState() => PdfConvertDialogState();
}

/// 对话框内部状态，暴露为公开类型以便测试验证
class PdfConvertDialogState extends State<PdfConvertDialog> {
  /// 当前已处理页数
  int currentPage = 0;

  /// 是否已完成
  bool isCompleted = false;

  /// 是否已取消
  bool isCancelled = false;

  /// 错误信息（null 表示无错误）
  String? errorMessage;

  /// 转换结果
  List<PdfPageContent> results = [];

  @override
  void initState() {
    super.initState();
    _startConversion();
  }

  /// 启动转换流程
  Future<void> _startConversion() async {
    try {
      final pages = await widget.aiService.convertPdfToStructured(
        pdfPath: widget.pdfPath,
        totalPages: widget.totalPages,
        onProgress: (current, total) {
          if (!isCancelled && mounted) {
            setState(() {
              currentPage = current;
            });
          }
        },
      );

      if (!isCancelled && mounted) {
        setState(() {
          results = pages;
          isCompleted = true;
        });
      }
    } catch (e) {
      if (!isCancelled && mounted) {
        setState(() {
          errorMessage = e.toString();
        });
      }
    }
  }

  /// 进度比例（0.0 ~ 1.0）
  double get progressRatio {
    if (widget.totalPages <= 0) return 0.0;
    return currentPage / widget.totalPages;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return AlertDialog(
      title: Text(
        isCompleted ? '转换完成' : '正在转换',
        style: theme.textTheme.titleLarge,
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 情感化提示文案
          Text(
            _statusMessage,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 16),
          // 进度条
          if (!isCompleted && errorMessage == null)
            ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: LinearProgressIndicator(
                value: progressRatio,
                minHeight: 6,
              ),
            ),
          // 完成状态图标
          if (isCompleted)
            Center(
              child: Icon(
                Icons.check_circle_outline,
                size: 48,
                color: colorScheme.primary,
              ),
            ),
          // 错误状态图标
          if (errorMessage != null)
            Center(
              child: Icon(
                Icons.error_outline,
                size: 48,
                color: colorScheme.error,
              ),
            ),
          const SizedBox(height: 8),
          // 页码进度文本
          if (!isCompleted && errorMessage == null)
            Center(
              child: Text(
                '$currentPage / ${widget.totalPages} 页',
                style: theme.textTheme.labelMedium?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                ),
              ),
            ),
        ],
      ),
      actions: [
        if (!isCompleted && errorMessage == null)
          TextButton(
            onPressed: () {
              isCancelled = true;
              Navigator.of(context).pop();
            },
            child: const Text('取消'),
          ),
        if (isCompleted)
          FilledButton(
            onPressed: () => Navigator.of(context).pop(results),
            child: const Text('太好了'),
          ),
        if (errorMessage != null)
          FilledButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('知道了'),
          ),
      ],
    );
  }

  /// 根据当前状态生成情感化文案
  String get _statusMessage {
    if (errorMessage != null) return 'AI 走神了，转换暂时中断。稍后再试试';
    if (isCompleted) return '转换完成！现在可以用 EPUB 模式阅读了';
    if (progressRatio < 0.3) return '别急，AI 在认真读每一页...';
    if (progressRatio < 0.7) return '已经读了一小半，AI 正在努力理解内容...';
    return '快好了，AI 正在整理最后几页...';
  }
}
