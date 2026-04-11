/// 书库页面 Provider 集成测试
///
/// 验证书库页面的核心逻辑：空状态判定、书籍列表展示、
/// 视图模式切换、搜索筛选。使用内存数据库和 ProviderContainer
/// 直接测试 Provider 行为，避免 Widget 测试中 Drift stream
/// disposal 与 FakeAsync 的冲突。
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:ai_reader/database/database.dart';
import 'package:ai_reader/database/daos/book_dao.dart';
import 'package:ai_reader/providers/book_provider.dart';
import 'package:ai_reader/providers/database_provider.dart';

import '../../database/engine/test_helpers.dart';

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

  group('书库空状态逻辑', () {
    test('无书籍时 filteredBookListProvider 返回空列表', () async {
      final books = await container.read(filteredBookListProvider.future);
      expect(books, isEmpty);
    });

    test('有书籍时 filteredBookListProvider 返回非空列表', () async {
      final dao = BookDao(db);
      await dao.upsert(testBook(id: 'b1', title: '人间失格'));

      final books = await container.read(filteredBookListProvider.future);
      expect(books, hasLength(1));
      expect(books.first.title, '人间失格');
    });
  });

  group('书库书籍展示', () {
    test('插入多本书后应全部返回', () async {
      final dao = BookDao(db);
      await dao.upsert(testBook(id: 'b1', title: '人间失格', author: '太宰治'));
      await dao.upsert(testBook(id: 'b2', title: '挪威的森林', author: '村上春树'));

      final books = await container.read(filteredBookListProvider.future);

      expect(books, hasLength(2));
      final titles = books.map((b) => b.title).toList();
      expect(titles, contains('人间失格'));
      expect(titles, contains('挪威的森林'));
    });

    test('书籍包含作者信息', () async {
      final dao = BookDao(db);
      await dao.upsert(testBook(id: 'b1', title: '测试', author: '张三'));

      final books = await container.read(filteredBookListProvider.future);
      expect(books.first.author, '张三');
    });

    test('软删除的书籍不出现在列表中', () async {
      final dao = BookDao(db);
      await dao.upsert(testBook(id: 'b1', title: '可见的书'));
      await dao.upsert(testBook(id: 'b2', title: '被删除的书'));
      await dao.softDelete('b2');

      final books = await container.read(filteredBookListProvider.future);

      expect(books, hasLength(1));
      expect(books.first.title, '可见的书');
    });
  });

  group('书库视图切换', () {
    test('默认视图模式为网格', () {
      final mode = container.read(libraryViewModeProvider);
      expect(mode, LibraryViewMode.grid);
    });

    test('切换到列表视图', () {
      container.read(libraryViewModeProvider.notifier).state =
          LibraryViewMode.list;
      final mode = container.read(libraryViewModeProvider);
      expect(mode, LibraryViewMode.list);
    });

    test('切换回网格视图', () {
      container.read(libraryViewModeProvider.notifier).state =
          LibraryViewMode.list;
      container.read(libraryViewModeProvider.notifier).state =
          LibraryViewMode.grid;
      final mode = container.read(libraryViewModeProvider);
      expect(mode, LibraryViewMode.grid);
    });
  });

  group('书库搜索', () {
    test('搜索关键词初始为空', () {
      final query = container.read(librarySearchQueryProvider);
      expect(query, '');
    });

    test('空关键词搜索返回空列表', () async {
      final results = await container.read(bookSearchProvider('').future);
      expect(results, isEmpty);
    });

    test('搜索匹配书名的书籍', () async {
      final dao = BookDao(db);
      await dao.upsert(testBook(id: 'b1', title: '人间失格'));
      await dao.upsert(testBook(id: 'b2', title: '挪威的森林'));

      final results = await container.read(bookSearchProvider('人间').future);

      expect(results, hasLength(1));
      expect(results.first.title, '人间失格');
    });

    test('搜索匹配作者的书籍', () async {
      final dao = BookDao(db);
      await dao.upsert(testBook(id: 'b1', title: '人间失格', author: '太宰治'));
      await dao.upsert(testBook(id: 'b2', title: '挪威的森林', author: '村上春树'));

      final results = await container.read(bookSearchProvider('太宰').future);

      expect(results, hasLength(1));
      expect(results.first.author, '太宰治');
    });

    test('搜索无匹配时返回空列表', () async {
      final dao = BookDao(db);
      await dao.upsert(testBook(id: 'b1', title: '人间失格'));

      final results = await container.read(
        bookSearchProvider('完全不存在的书').future,
      );

      expect(results, isEmpty);
    });

    test('搜索不包含软删除的书籍', () async {
      final dao = BookDao(db);
      await dao.upsert(testBook(id: 'b1', title: '人间失格'));
      await dao.softDelete('b1');

      final results = await container.read(bookSearchProvider('人间').future);

      expect(results, isEmpty);
    });
  });

  group('书库分类筛选', () {
    test('分类筛选初始为 null（全部）', () {
      final category = container.read(libraryFilterCategoryProvider);
      expect(category, isNull);
    });

    test('无筛选时返回全部书籍', () async {
      final dao = BookDao(db);
      await dao.upsert(testBook(id: 'b1', category: '小说'));
      await dao.upsert(testBook(id: 'b2', category: '技术'));

      final books = await container.read(filteredBookListProvider.future);
      expect(books, hasLength(2));
    });

    test('按分类筛选只返回匹配的书籍', () async {
      final dao = BookDao(db);
      await dao.upsert(testBook(id: 'b1', category: '小说'));
      await dao.upsert(testBook(id: 'b2', category: '技术'));

      container.read(libraryFilterCategoryProvider.notifier).state = '小说';

      final books = await container.read(filteredBookListProvider.future);

      expect(books, hasLength(1));
      expect(books.first.category, '小说');
    });

    test('分类列表包含所有去重分类', () async {
      final dao = BookDao(db);
      await dao.upsert(testBook(id: 'b1', category: '小说'));
      await dao.upsert(testBook(id: 'b2', category: '技术'));
      await dao.upsert(testBook(id: 'b3', category: '小说'));

      final categories = await container.read(bookCategoriesProvider.future);

      expect(categories, hasLength(2));
      expect(categories, contains('小说'));
      expect(categories, contains('技术'));
    });

    test('重置分类筛选后返回全部书籍', () async {
      final dao = BookDao(db);
      await dao.upsert(testBook(id: 'b1', category: '小说'));
      await dao.upsert(testBook(id: 'b2', category: '技术'));

      // 设置筛选
      container.read(libraryFilterCategoryProvider.notifier).state = '小说';
      var books = await container.read(filteredBookListProvider.future);
      expect(books, hasLength(1));

      // 重置筛选
      container.read(libraryFilterCategoryProvider.notifier).state = null;
      books = await container.read(filteredBookListProvider.future);
      expect(books, hasLength(2));
    });
  });
}
