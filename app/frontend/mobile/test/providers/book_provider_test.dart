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

  group('libraryViewModeProvider', () {
    test('初始值应为 grid', () {
      final mode = container.read(libraryViewModeProvider);
      expect(mode, LibraryViewMode.grid);
    });

    test('切换为 list 后应返回 list', () {
      container.read(libraryViewModeProvider.notifier).state =
          LibraryViewMode.list;
      final mode = container.read(libraryViewModeProvider);
      expect(mode, LibraryViewMode.list);
    });
  });

  group('librarySearchQueryProvider', () {
    test('初始值应为空字符串', () {
      final query = container.read(librarySearchQueryProvider);
      expect(query, '');
    });

    test('设置搜索词后应返回该值', () {
      container.read(librarySearchQueryProvider.notifier).state = '测试';
      final query = container.read(librarySearchQueryProvider);
      expect(query, '测试');
    });
  });

  group('libraryFilterCategoryProvider', () {
    test('初始值应为 null（全部分类）', () {
      final category = container.read(libraryFilterCategoryProvider);
      expect(category, isNull);
    });

    test('设置分类后应返回该值', () {
      container.read(libraryFilterCategoryProvider.notifier).state = '小说';
      final category = container.read(libraryFilterCategoryProvider);
      expect(category, '小说');
    });
  });

  group('bookSearchProvider', () {
    test('空关键词应返回空列表', () async {
      final results = await container.read(bookSearchProvider('').future);
      expect(results, isEmpty);
    });

    test('搜索应返回匹配的书籍', () async {
      final dao = BookDao(db);
      await dao.upsert(testBook(id: 'b1', title: '人间失格'));
      await dao.upsert(testBook(id: 'b2', title: '挪威的森林'));

      final results = await container.read(bookSearchProvider('人间').future);

      expect(results, hasLength(1));
      expect(results.first.title, '人间失格');
    });
  });

  group('bookCategoriesProvider', () {
    test('空数据库应返回空列表', () async {
      final categories = await container.read(bookCategoriesProvider.future);
      expect(categories, isEmpty);
    });

    test('应返回去重的分类列表', () async {
      final dao = BookDao(db);
      await dao.upsert(testBook(id: 'b1', category: '小说'));
      await dao.upsert(testBook(id: 'b2', category: '技术'));
      await dao.upsert(testBook(id: 'b3', category: '小说'));

      final categories = await container.read(bookCategoriesProvider.future);

      expect(categories, hasLength(2));
      expect(categories, contains('小说'));
      expect(categories, contains('技术'));
    });
  });

  group('filteredBookListProvider', () {
    test('无筛选时应返回全部书籍', () async {
      final dao = BookDao(db);
      await dao.upsert(testBook(id: 'b1', category: '小说'));
      await dao.upsert(testBook(id: 'b2', category: '技术'));

      final books = await container.read(filteredBookListProvider.future);

      expect(books, hasLength(2));
    });

    test('按分类筛选应只返回匹配的书籍', () async {
      final dao = BookDao(db);
      await dao.upsert(testBook(id: 'b1', category: '小说'));
      await dao.upsert(testBook(id: 'b2', category: '技术'));

      // 设置筛选分类
      container.read(libraryFilterCategoryProvider.notifier).state = '小说';

      final books = await container.read(filteredBookListProvider.future);

      expect(books, hasLength(1));
      expect(books.first.category, '小说');
    });
  });
}
