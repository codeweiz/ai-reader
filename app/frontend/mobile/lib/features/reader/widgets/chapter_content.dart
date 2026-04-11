/// 章节内容渲染组件
///
/// 将 EPUB 章节的纯文本内容渲染为可选中的富文本。
/// 使用 ReaderTheme 控制字体、行高、边距等排版参数。
/// 正文最大宽度限制在 kReaderMaxContentWidth 以内（大屏居中）。
library;

import 'package:flutter/material.dart';

import '../../../core/constants.dart';
import '../../../core/theme/reader_theme.dart';

/// 章节内容 — 纯文本渲染
///
/// [title] 章节标题
/// [content] 章节纯文本内容
/// [fontSize] 用户自定义字号
/// [lineHeight] 用户自定义行高
/// [textColor] 文字颜色（根据背景自适应）
class ChapterContent extends StatelessWidget {
  const ChapterContent({
    super.key,
    required this.title,
    required this.content,
    this.fontSize,
    this.lineHeight,
    this.textColor,
  });

  final String title;
  final String content;
  final double? fontSize;
  final double? lineHeight;
  final Color? textColor;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final readerTheme = theme.extension<ReaderTheme>();

    final effectiveFontSize =
        fontSize ?? readerTheme?.bodyStyle.fontSize ?? 18.0;
    final effectiveLineHeight = lineHeight ?? readerTheme?.lineSpacing ?? 1.8;
    final effectiveTextColor =
        textColor ?? readerTheme?.textColor ?? theme.colorScheme.onSurface;
    final paragraphSpacing = readerTheme?.paragraphSpacing ?? 16.0;
    final padding =
        readerTheme?.contentPadding ??
        const EdgeInsets.symmetric(horizontal: 24.0, vertical: 16.0);

    final bodyStyle = TextStyle(
      fontSize: effectiveFontSize,
      height: effectiveLineHeight,
      color: effectiveTextColor,
      letterSpacing: 0.3,
    );

    final headingStyle = TextStyle(
      fontSize: effectiveFontSize + 6,
      height: 1.4,
      fontWeight: FontWeight.w600,
      color: effectiveTextColor,
    );

    // 按段落拆分
    final paragraphs = content.split(RegExp(r'\n{2,}'));

    return SingleChildScrollView(
      padding: padding,
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: kReaderMaxContentWidth),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // 章节标题
              const SizedBox(height: 32),
              SelectableText(title, style: headingStyle),
              const SizedBox(height: 24),
              // 正文段落
              ...paragraphs.map((paragraph) {
                final trimmed = paragraph.trim();
                if (trimmed.isEmpty) {
                  return SizedBox(height: paragraphSpacing);
                }
                return Padding(
                  padding: EdgeInsets.only(bottom: paragraphSpacing),
                  child: SelectableText(trimmed, style: bodyStyle),
                );
              }),
              // 底部留白（阅读至末尾时不贴底）
              const SizedBox(height: 80),
            ],
          ),
        ),
      ),
    );
  }
}
