/// 数据库 Provider 测试
///
/// 验证 databaseProvider 和 bookDaoProvider 的依赖注入行为。
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:ai_reader/database/database.dart';
import 'package:ai_reader/database/daos/book_dao.dart';
import 'package:ai_reader/providers/database_provider.dart';

void main() {
  group('databaseProvider', () {
    test('未 override 时应抛出 UnimplementedError', () {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      expect(
        () => container.read(databaseProvider),
        throwsA(isA<UnimplementedError>()),
      );
    });

    test('override 后应返回注入的数据库实例', () {
      final db = AppDatabase(NativeDatabase.memory());
      final container = ProviderContainer(
        overrides: [databaseProvider.overrideWithValue(db)],
      );
      addTearDown(() async {
        container.dispose();
        await db.close();
      });

      expect(container.read(databaseProvider), same(db));
    });
  });

  group('bookDaoProvider', () {
    test('应返回 BookDao 实例', () {
      final db = AppDatabase(NativeDatabase.memory());
      final container = ProviderContainer(
        overrides: [databaseProvider.overrideWithValue(db)],
      );
      addTearDown(() async {
        container.dispose();
        await db.close();
      });

      final dao = container.read(bookDaoProvider);
      expect(dao, isA<BookDao>());
    });
  });
}
