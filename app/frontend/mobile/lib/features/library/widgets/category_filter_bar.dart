/// 分类筛选横向 Chip 栏
///
/// 展示"全部"+ 数据库中已有分类的 FilterChip 横向滚动。
/// 选中分类后通过 Riverpod 驱动书籍列表刷新。
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../providers/book_provider.dart';

/// 分类筛选栏 — 横向可滚动 Chip 列表
class CategoryFilterBar extends ConsumerWidget {
  const CategoryFilterBar({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final categoriesAsync = ref.watch(bookCategoriesProvider);
    final selectedCategory = ref.watch(libraryFilterCategoryProvider);

    return categoriesAsync.when(
      data: (categories) {
        if (categories.isEmpty) return const SizedBox.shrink();
        return SizedBox(
          height: 48,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            itemCount: categories.length + 1,
            separatorBuilder: (_, __) => const SizedBox(width: 8),
            itemBuilder: (context, index) {
              if (index == 0) {
                return _CategoryChip(
                  label: '全部',
                  isSelected: selectedCategory == null,
                  onSelected: () {
                    ref.read(libraryFilterCategoryProvider.notifier).state =
                        null;
                  },
                );
              }
              final category = categories[index - 1];
              return _CategoryChip(
                label: category,
                isSelected: selectedCategory == category,
                onSelected: () {
                  ref.read(libraryFilterCategoryProvider.notifier).state =
                      category;
                },
              );
            },
          ),
        );
      },
      loading: () => const SizedBox(height: 48),
      error: (_, __) => const SizedBox.shrink(),
    );
  }
}

/// 单个分类 Chip
class _CategoryChip extends StatelessWidget {
  const _CategoryChip({
    required this.label,
    required this.isSelected,
    required this.onSelected,
  });

  final String label;
  final bool isSelected;
  final VoidCallback onSelected;

  @override
  Widget build(BuildContext context) {
    return FilterChip(
      label: Text(label),
      selected: isSelected,
      onSelected: (_) => onSelected(),
    );
  }
}
