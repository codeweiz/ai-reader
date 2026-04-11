/// 应用外壳 — 底部导航容器
///
/// 使用 M3 NavigationBar 实现底部 3 Tab 导航：
/// 主页（Home）、书库（Library）、AI 对话（AI Chat）。
library;

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

/// AppShell — 包含底部导航的应用外壳
///
/// 配合 go_router 的 StatefulShellRoute.indexedStack 使用，
/// 保持各 Tab 页面状态不丢失。
class AppShell extends StatelessWidget {
  const AppShell({super.key, required this.navigationShell});

  /// go_router 提供的导航 Shell
  final StatefulNavigationShell navigationShell;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: navigationShell,
      bottomNavigationBar: NavigationBar(
        selectedIndex: navigationShell.currentIndex,
        onDestinationSelected: (index) {
          // 使用 goBranch 切换 Tab，保持各分支独立栈
          navigationShell.goBranch(
            index,
            initialLocation: index == navigationShell.currentIndex,
          );
        },
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home),
            label: '主页',
          ),
          NavigationDestination(
            icon: Icon(Icons.library_books_outlined),
            selectedIcon: Icon(Icons.library_books),
            label: '书库',
          ),
          NavigationDestination(
            icon: Icon(Icons.auto_awesome_outlined),
            selectedIcon: Icon(Icons.auto_awesome),
            label: 'AI',
          ),
        ],
      ),
    );
  }
}
