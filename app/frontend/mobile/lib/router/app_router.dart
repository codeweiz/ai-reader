/// go_router 路由配置
///
/// 声明式路由定义，底部 3 Tab 使用 StatefulShellRoute.indexedStack。
/// 所有路由路径常量集中定义，便于维护。
library;

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../features/ai_chat/screens/ai_chat_screen.dart';
import '../features/book_detail/screens/book_detail_screen.dart';
import '../features/home/screens/home_screen.dart';
import '../features/library/screens/library_screen.dart';
import '../features/profile/screens/profile_screen.dart';
import '../features/reader/screens/reader_screen.dart';
import 'app_shell.dart';

/// 路由路径常量
class AppRoutes {
  const AppRoutes._();

  static const String home = '/home';
  static const String library = '/library';
  static const String ai = '/ai';
  static const String bookDetail = '/books/:id';
  static const String reader = '/reader/:id';
  static const String profile = '/profile';
}

/// 全局路由实例
final GoRouter appRouter = GoRouter(
  initialLocation: AppRoutes.home,
  debugLogDiagnostics: true,
  routes: [
    // 底部 3 Tab — 使用 StatefulShellRoute 保持各分支页面状态
    StatefulShellRoute.indexedStack(
      builder: (context, state, navigationShell) {
        return AppShell(navigationShell: navigationShell);
      },
      branches: [
        // Tab 1: 主页
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: AppRoutes.home,
              builder: (context, state) => const HomeScreen(),
            ),
          ],
        ),
        // Tab 2: 书库
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: AppRoutes.library,
              builder: (context, state) => const LibraryScreen(),
            ),
          ],
        ),
        // Tab 3: AI 对话
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: AppRoutes.ai,
              builder: (context, state) => const AiChatScreen(),
            ),
          ],
        ),
      ],
    ),
    // 书籍详情（二级页面）
    GoRoute(
      path: AppRoutes.bookDetail,
      builder: (context, state) {
        final bookId = state.pathParameters['id']!;
        return BookDetailScreen(bookId: bookId);
      },
    ),
    // 阅读器（二级页面）
    GoRoute(
      path: AppRoutes.reader,
      builder: (context, state) {
        final bookId = state.pathParameters['id']!;
        return ReaderScreen(bookId: bookId);
      },
    ),
    // 我的（二级页面，从主页右上角进入）
    GoRoute(
      path: AppRoutes.profile,
      builder: (context, state) => const ProfileScreen(),
    ),
  ],
);
