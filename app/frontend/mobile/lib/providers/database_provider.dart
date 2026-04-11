/// 数据库 Provider
///
/// 提供 AppDatabase 单例和各 DAO 实例。
/// 整个应用共享同一个数据库连接。
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../database/database.dart';
import '../database/daos/book_dao.dart';

/// 数据库实例 Provider
///
/// 需要在应用启动时通过 override 注入实际的 QueryExecutor。
/// 测试时注入 `NativeDatabase.memory()`。
///
/// 使用方式：
/// ```dart
/// ProviderScope(
///   overrides: [
///     databaseProvider.overrideWithValue(AppDatabase(executor)),
///   ],
///   child: const AIReaderApp(),
/// )
/// ```
final databaseProvider = Provider<AppDatabase>((ref) {
  throw UnimplementedError(
    '必须在 ProviderScope 中 override databaseProvider，'
    '注入实际的 AppDatabase 实例。',
  );
});

/// BookDao Provider — 依赖数据库实例
final bookDaoProvider = Provider<BookDao>((ref) {
  final db = ref.watch(databaseProvider);
  return BookDao(db);
});
