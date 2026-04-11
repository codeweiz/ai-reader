/// 阅读器页面
///
/// EPUB 渲染 + 即时释义卡片 + 深度解读面板。
/// 追求极简沉浸，辅助功能不打断阅读流。
library;

import 'package:flutter/material.dart';

import '../../../core/theme/reader_theme.dart';

/// 阅读器 — 沉浸式阅读体验
class ReaderScreen extends StatelessWidget {
  const ReaderScreen({super.key, required this.bookId});

  /// 书籍 ID（路由参数）
  final String bookId;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final readerTheme = theme.extension<ReaderTheme>();
    final backgroundColor =
        readerTheme?.backgroundColor ?? theme.colorScheme.surface;

    return Scaffold(
      backgroundColor: backgroundColor,
      appBar: AppBar(
        backgroundColor: backgroundColor,
        elevation: 0,
        scrolledUnderElevation: 0,
        leading: IconButton(
          onPressed: () => Navigator.of(context).pop(),
          icon: const Icon(Icons.arrow_back),
        ),
        actions: [
          IconButton(
            onPressed: () {
              // 后续实现：阅读器设置（字号、行距、背景色）
            },
            icon: const Icon(Icons.text_fields),
          ),
          IconButton(
            onPressed: () {
              // 后续实现：目录
            },
            icon: const Icon(Icons.list),
          ),
        ],
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 640),
          child: Padding(
            padding:
                readerTheme?.contentPadding ??
                const EdgeInsets.symmetric(horizontal: 24.0),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  '阅读器正在搭建中',
                  style:
                      readerTheme?.headingStyle ??
                      theme.textTheme.headlineSmall,
                ),
                const SizedBox(height: 16),
                Text(
                  '别急，好的阅读体验值得等待',
                  style:
                      readerTheme?.bodyStyle?.copyWith(
                        color: readerTheme.textColor.withValues(alpha: 0.6),
                      ) ??
                      theme.textTheme.bodyLarge,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
