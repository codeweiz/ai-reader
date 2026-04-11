/// 书籍 Provider 测试
///
/// 验证 bookListProvider 和 bookDetailProvider 正确连接数据库。
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:ai_reader/database/database.dart';
import 'package:ai_reader/database/daos/book_dao.dart';
import 'package:ai_reader/providers/book_provider.dart';
import 'package:ai_reader/providers/database_provider.dart';

import '../database/engine/test_helpers.dart';

void main() {
  late AppDatabase db;
  late ProviderContainer container;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    container = ProviderContainer(
      overrides: [databaseProvider.overrideWithValue(db)],
    );
  });

  tearDown(() async {
    container.dispose();
    await db.close();
  });

  group('bookListProvider', () {
    test('初始应为 loading 然后变为空列表', () async {
      // 等待 stream 产出第一个值
      await container.read(bookListProvider.future);

      final value = container.read(bookListProvider);
      expect(value.hasValue, isTrue);
      expect(value.value, isEmpty);
    });

    test('插入书籍后应反映在列表中', () async {
      final dao = BookDao(db);
      await dao.upsert(testBook(id: 'book-1', title: '测试'));

      // 等待 stream 更新
      final books = await container.read(bookListProvider.future);

      expect(books, hasLength(1));
      expect(books.first.title, '测试');
    });
  });

  group('bookDetailProvider', () {
    test('查询存在的书籍应返回数据', () async {
      final dao = BookDao(db);
      await dao.upsert(testBook(id: 'book-1', title: '详情测试'));

      final book = await container.read(bookDetailProvider('book-1').future);

      expect(book, isNotNull);
      expect(book!.title, '详情测试');
    });

    test('查询不存在的书籍应返回 null', () async {
      final book = await container.read(
        bookDetailProvider('nonexistent').future,
      );

      expect(book, isNull);
    });
  });
}
