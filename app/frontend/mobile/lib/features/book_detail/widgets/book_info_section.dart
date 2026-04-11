/// 书籍信息区
///
/// 展示书名、作者、格式徽章、分类标签和可展开的描述文本。
/// 纯展示组件，数据通过构造函数注入。
library;

import 'package:flutter/material.dart';

import '../../../database/database.dart';

/// 书籍信息区 — 书名、作者、标签、描述
///
/// [book] 书籍数据
class BookInfoSection extends StatelessWidget {
  const BookInfoSection({super.key, required this.book});

  final BookEntry book;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 书名
          Text(book.title, style: theme.textTheme.headlineMedium),
          const SizedBox(height: 4),
          // 作者
          if (book.author != null && book.author!.isNotEmpty)
            Text(
              book.author!,
              style: theme.textTheme.titleSmall?.copyWith(
                color: colorScheme.onSurfaceVariant,
              ),
            ),
          const SizedBox(height: 12),
          // 标签行：格式 + 分类
          _TagRow(book: book),
          // 描述
          if (book.description != null && book.description!.isNotEmpty) ...[
            const SizedBox(height: 16),
            _ExpandableDescription(description: book.description!),
          ],
        ],
      ),
    );
  }
}

/// 格式徽章 + 分类标签行
class _TagRow extends StatelessWidget {
  const _TagRow({required this.book});

  final BookEntry book;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Wrap(
      spacing: 8,
      runSpacing: 4,
      children: [
        // 格式徽章
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
          decoration: BoxDecoration(
            color: colorScheme.primaryContainer,
            borderRadius: BorderRadius.circular(4),
          ),
          child: Text(
            book.format.toUpperCase(),
            style: textTheme.labelSmall?.copyWith(
              color: colorScheme.onPrimaryContainer,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        // 分类标签
        if (book.category != null && book.category!.isNotEmpty)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
            decoration: BoxDecoration(
              color: colorScheme.secondaryContainer,
              borderRadius: BorderRadius.circular(4),
            ),
            child: Text(
              book.category!,
              style: textTheme.labelSmall?.copyWith(
                color: colorScheme.onSecondaryContainer,
              ),
            ),
          ),
        // 语言标签
        if (book.language != null && book.language!.isNotEmpty)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
            decoration: BoxDecoration(
              color: colorScheme.tertiaryContainer,
              borderRadius: BorderRadius.circular(4),
            ),
            child: Text(
              book.language!,
              style: textTheme.labelSmall?.copyWith(
                color: colorScheme.onTertiaryContainer,
              ),
            ),
          ),
      ],
    );
  }
}

/// 可展开的描述文本
///
/// 默认最多显示 4 行，点击可展开全文。
class _ExpandableDescription extends StatefulWidget {
  const _ExpandableDescription({required this.description});

  final String description;

  @override
  State<_ExpandableDescription> createState() => _ExpandableDescriptionState();
}

class _ExpandableDescriptionState extends State<_ExpandableDescription> {
  bool _expanded = false;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        AnimatedCrossFade(
          firstChild: Text(
            widget.description,
            style: theme.textTheme.bodyMedium,
            maxLines: 4,
            overflow: TextOverflow.ellipsis,
          ),
          secondChild: Text(
            widget.description,
            style: theme.textTheme.bodyMedium,
          ),
          crossFadeState: _expanded
              ? CrossFadeState.showSecond
              : CrossFadeState.showFirst,
          duration: const Duration(milliseconds: 200),
        ),
        // 展开/收起按钮（仅在文本可能超过 4 行时有意义）
        GestureDetector(
          onTap: () => setState(() => _expanded = !_expanded),
          child: Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Text(
              _expanded ? '收起' : '展开',
              style: theme.textTheme.labelMedium?.copyWith(
                color: colorScheme.primary,
              ),
            ),
          ),
        ),
      ],
    );
  }
}
