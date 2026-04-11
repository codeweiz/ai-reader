/// 泛型 DAO Provider 工厂
///
/// 简化 DAO Provider 的创建，统一从 databaseProvider 获取数据库实例。
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../database/database.dart';
import '../database_provider.dart';

/// 泛型 DAO Provider 工厂
///
/// 使用示例：
/// ```dart
/// final bookDaoProvider = daoProvider<BookDao>((db) => BookDao(db));
/// ```
Provider<T> daoProvider<T>(T Function(AppDatabase) factory) {
  return Provider<T>((ref) => factory(ref.watch(databaseProvider)));
}
