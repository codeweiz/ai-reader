/// 读后感悟页面
///
/// MVP 占位页面，展示情感化空状态。
/// 后续实现：AI 主动发起上下文对话，基于标注和阅读历史。
library;

import 'package:flutter/material.dart';

import '../../../widgets/empty_state.dart';

/// 读后感悟 — 每本书都值得一次回味
class PostReadingScreen extends StatelessWidget {
  const PostReadingScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('读后感悟')),
      body: const EmptyState(
        icon: Icons.psychology,
        message: '每本书都值得一次回味\n读后陪伴功能即将上线',
      ),
    );
  }
}
