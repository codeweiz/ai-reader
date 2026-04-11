/// 书籍长按操作底部弹窗
///
/// 展示快捷操作：继续阅读、书籍详情、删除。
/// M3 BottomSheet 风格，圆角 28dp。
library;

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../database/database.dart';

/// 显示书籍操作底部弹窗
///
/// 提供继续阅读、查看详情、删除书籍三个操作。
/// [onDelete] 回调由调用方处理实际删除逻辑。
void showBookActionSheet({
  required BuildContext context,
  required BookEntry book,
  VoidCallback? onDelete,
}) {
  showModalBottomSheet<void>(
    context: context,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
    ),
    builder: (sheetContext) {
      return _BookActionSheetContent(book: book, onDelete: onDelete);
    },
  );
}

/// 底部弹窗内容
class _BookActionSheetContent extends StatelessWidget {
  const _BookActionSheetContent({required this.book, this.onDelete});

  final BookEntry book;
  final VoidCallback? onDelete;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // 拖拽手柄
            Container(
              width: 32,
              height: 4,
              margin: const EdgeInsets.only(bottom: 16),
              decoration: BoxDecoration(
                color: colorScheme.onSurfaceVariant.withValues(alpha: 0.4),
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            // 书名标题
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: Text(
                book.title,
                style: theme.textTheme.titleMedium,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            const SizedBox(height: 8),
            // 继续阅读
            ListTile(
              leading: Icon(
                Icons.menu_book_rounded,
                color: colorScheme.primary,
              ),
              title: const Text('继续阅读'),
              onTap: () {
                Navigator.pop(context);
                context.go('/reader/${book.id}');
              },
            ),
            // 书籍详情
            ListTile(
              leading: Icon(
                Icons.info_outline_rounded,
                color: colorScheme.onSurface,
              ),
              title: const Text('书籍详情'),
              onTap: () {
                Navigator.pop(context);
                context.go('/books/${book.id}');
              },
            ),
            // 删除
            ListTile(
              leading: Icon(
                Icons.delete_outline_rounded,
                color: colorScheme.error,
              ),
              title: Text('删除书籍', style: TextStyle(color: colorScheme.error)),
              onTap: () {
                Navigator.pop(context);
                onDelete?.call();
              },
            ),
          ],
        ),
      ),
    );
  }
}
