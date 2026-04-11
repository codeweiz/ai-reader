/// 知识图谱页面
///
/// MVP 占位页面，展示情感化空状态。
/// 后续实现：交互式节点图（Obsidian 风格），跨书关联可视化。
library;

import 'package:flutter/material.dart';

import '../../../widgets/empty_state.dart';

/// 知识图谱 — 知识的河流终将汇聚
class KnowledgeScreen extends StatelessWidget {
  const KnowledgeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('知识图谱')),
      body: const EmptyState(icon: Icons.hub, message: '知识的河流终将汇聚\n知识关联功能即将上线'),
    );
  }
}
