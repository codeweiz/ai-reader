/// AI-Reader 应用入口
///
/// AI 驱动的跨平台智能阅读器。
/// 核心理念：不只解决"怎么读"，更解决"读完之后做什么"。
library;

import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import 'core/constants.dart';
import 'core/theme/app_theme.dart';
import 'database/database.dart';
import 'providers/database_provider.dart';
import 'providers/service_provider.dart';
import 'router/app_router.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // 初始化 Hive KV 存储（音色偏好、配置缓存等）
  await Hive.initFlutter();

  final appDir = await getApplicationDocumentsDirectory();
  final dbFile = File(p.join(appDir.path, kDatabaseFileName));
  final database = AppDatabase(NativeDatabase(dbFile));

  runApp(
    ProviderScope(
      overrides: [databaseProvider.overrideWithValue(database)],
      child: const AIReaderApp(),
    ),
  );
}

/// AI-Reader 根 Widget
///
/// 使用 Riverpod ProviderScope 管理全局状态，
/// 通过 MaterialApp.router 接入 go_router 路由。
/// 支持 Light / Dark 主题自动切换，E-Ink 模式后续通过设置页手动切换。
class AIReaderApp extends StatelessWidget {
  const AIReaderApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      title: 'AI-Reader',
      debugShowCheckedModeBanner: false,
      // M3 三套主题
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      themeMode: ThemeMode.system,
      // go_router 路由
      routerConfig: appRouter,
    );
  }
}
