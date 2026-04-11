/// 表定义接口
///
/// 定义表的类型契约，用于约束引擎 Mixin 的泛型参数。
/// 业务表通过 implements 声明实现这些接口。
library;

import 'package:drift/drift.dart';

/// 文本主键
abstract class HasId {
  TextColumn get id;
}

/// 时间戳
abstract class HasTimestamps {
  DateTimeColumn get createdAt;
  DateTimeColumn get updatedAt;
}

/// 软删除
abstract class SoftDeletable {
  DateTimeColumn get deletedAt;
}

/// 同步标记
abstract class Syncable {
  BoolColumn get needsSync;
}
