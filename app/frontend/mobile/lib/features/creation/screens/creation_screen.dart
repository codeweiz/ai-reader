/// 创作工作台页面
///
/// MVP 占位页面，展示情感化空状态。
/// 后续实现：素材面板 → 结构建议 → 初稿 → 编辑 → 导出。
library;

import 'package:flutter/material.dart';

import '../../../widgets/empty_state.dart';

/// 创作工作台 — 好的想法值得被记录
class CreationScreen extends StatelessWidget {
  const CreationScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('创作工作台')),
      body: const EmptyState(
        icon: Icons.edit_note,
        message: '好的想法值得被记录\n创作功能即将上线',
      ),
    );
  }
}
