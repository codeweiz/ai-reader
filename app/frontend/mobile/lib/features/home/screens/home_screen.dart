/// 主页
///
/// 应用首页，展示每日哲句、继续阅读、阅读统计。
/// 右上角头像按钮可跳转到"我的"页面。
/// 使用 Riverpod ConsumerWidget 连接数据 Provider。
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../widgets/greeting_header.dart';
import '../widgets/daily_quote.dart';
import '../widgets/continue_reading_list.dart';
import '../widgets/reading_stats_card.dart';

/// 主页 — 你的阅读旅程从这里开始
///
/// 布局从上到下：
/// 1. 问候语 + 日期
/// 2. 每日哲句
/// 3. 继续阅读（有阅读记录时显示）
/// 4. 阅读统计
class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colorScheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('AI-Reader'),
        actions: [
          // 头像按钮 — 跳转到"我的"页面
          IconButton(
            onPressed: () => context.push('/profile'),
            icon: CircleAvatar(
              radius: 16,
              backgroundColor: colorScheme.primaryContainer,
              child: Icon(
                Icons.person_outline,
                size: 20,
                color: colorScheme.onPrimaryContainer,
              ),
            ),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: const SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // 问候语 + 日期
            GreetingHeader(),
            // 每日哲句
            DailyQuote(),
            // 继续阅读（空列表时自动隐藏）
            ContinueReadingList(),
            // 阅读统计
            ReadingStatsCard(),
            // 底部留白
            SizedBox(height: 32),
          ],
        ),
      ),
    );
  }
}
