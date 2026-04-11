/// 阅读器顶部栏
///
/// 显示书名、返回按钮和书签切换按钮。
/// 通过动画控制显示/隐藏，点击阅读区域中央切换可见性。
library;

import 'package:flutter/material.dart';

/// 阅读器顶栏 — 书名 + 返回 + 书签
///
/// [title] 书名
/// [visible] 是否可见
/// [onBack] 返回按钮回调
/// [isBookmarked] 当前章节是否已添加书签（可选）
/// [onToggleBookmark] 切换书签回调（可选）
class ReaderTopBar extends StatelessWidget {
  const ReaderTopBar({
    super.key,
    required this.title,
    required this.visible,
    required this.onBack,
    this.isBookmarked = false,
    this.onToggleBookmark,
  });

  final String title;
  final bool visible;
  final VoidCallback onBack;

  /// 当前章节是否已添加书签
  final bool isBookmarked;

  /// 切换书签回调
  final VoidCallback? onToggleBookmark;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return AnimatedSlide(
      offset: visible ? Offset.zero : const Offset(0, -1),
      duration: const Duration(milliseconds: 200),
      child: AnimatedOpacity(
        opacity: visible ? 1.0 : 0.0,
        duration: const Duration(milliseconds: 200),
        child: Container(
          decoration: BoxDecoration(
            color: colorScheme.surface.withValues(alpha: 0.95),
            border: Border(
              bottom: BorderSide(
                color: colorScheme.outlineVariant.withValues(alpha: 0.3),
              ),
            ),
          ),
          child: SafeArea(
            bottom: false,
            child: SizedBox(
              height: 56,
              child: Row(
                children: [
                  IconButton(
                    onPressed: onBack,
                    icon: const Icon(Icons.arrow_back),
                  ),
                  const SizedBox(width: 4),
                  Expanded(
                    child: Text(
                      title,
                      style: theme.textTheme.titleMedium,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  // 书签切换按钮
                  if (onToggleBookmark != null)
                    IconButton(
                      onPressed: onToggleBookmark,
                      icon: Icon(
                        isBookmarked ? Icons.bookmark : Icons.bookmark_border,
                      ),
                      tooltip: isBookmarked ? '移除书签' : '添加书签',
                      color: isBookmarked ? colorScheme.primary : null,
                    ),
                  const SizedBox(width: 8),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
