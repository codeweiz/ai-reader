/// 书库页面
///
/// 展示用户的书籍收藏，支持多视图切换（书架/作者/分类/时间线/进度/关系）。
/// 空状态使用情感化文案引导用户开始阅读。
library;

import 'package:flutter/material.dart';

import '../../../widgets/empty_state.dart';

/// 书库 — 你的个人书架
class LibraryScreen extends StatelessWidget {
  const LibraryScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('书库'),
        actions: [
          IconButton(
            onPressed: () {
              // 后续实现：搜索书籍
            },
            icon: const Icon(Icons.search),
          ),
          IconButton(
            onPressed: () {
              // 后续实现：切换视图模式
            },
            icon: const Icon(Icons.grid_view_rounded),
          ),
        ],
      ),
      body: const EmptyState(
        icon: Icons.library_books_outlined,
        message: '你的阅读之旅，从第一本书开始。\n告诉 AI 你想读什么，或导入一本书。',
        actionLabel: '导入书籍',
      ),
    );
  }
}
