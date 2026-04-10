---
name: mobile-patterns
description: Flutter 跨平台客户端开发模式模板，包含离线优先数据层、Drift DAO、Provider、页面示例
user-invocable: false
---

# Flutter 跨平台客户端开发模式

## 功能模块结构（离线优先）

新建功能（以 book 为例，在 `app/frontend/mobile/lib/` 下）：

1. `database/tables/books.dart` — Drift 表定义（本地存储）
2. `database/daos/book_dao.dart` — 数据访问对象（本地 CRUD）
3. `models/book.dart` — 数据模型
4. `services/book_service.dart` — 服务层（本地 + 远程）
5. `providers/book_provider.dart` — Riverpod provider
6. `features/library/screens/library_screen.dart` — 页面
7. `features/library/widgets/book_card.dart` — 模块内组件

## 数据模型

```dart
// models/book.dart
import 'package:freezed_annotation/freezed_annotation.dart';

part 'book.freezed.dart';
part 'book.g.dart';

@freezed
class Book with _$Book {
  const factory Book({
    required String id,
    required String title,
    String? author,
    String? coverPath,     // 本地文件路径
    String? coverUrl,      // 云端 URL
    required String format, // epub, txt, pdf
    required int totalPages,
    required DateTime importedAt,
    DateTime? lastReadAt,
    @Default(0.0) double progress,
    @Default(false) bool isIndexed, // AI 向量化是否完成
  }) = _Book;

  factory Book.fromJson(Map<String, dynamic> json) => _$BookFromJson(json);
}
```

## Drift 本地数据库表

```dart
// database/tables/books.dart
import 'package:drift/drift.dart';

class Books extends Table {
  TextColumn get id => text()();
  TextColumn get title => text()();
  TextColumn get author => text().nullable()();
  TextColumn get coverPath => text().nullable()();
  TextColumn get format => text()();
  IntColumn get totalPages => integer().withDefault(const Constant(0))();
  DateTimeColumn get importedAt => dateTime()();
  DateTimeColumn get lastReadAt => dateTime().nullable()();
  RealColumn get progress => real().withDefault(const Constant(0.0))();
  BoolColumn get isIndexed => boolean().withDefault(const Constant(false))();
  // 同步字段
  DateTimeColumn get updatedAt => dateTime()();
  BoolColumn get needsSync => boolean().withDefault(const Constant(true))();

  @override
  Set<Column> get primaryKey => {id};
}
```

## Drift DAO 模式

```dart
// database/daos/book_dao.dart
import 'package:drift/drift.dart';
import '../database.dart';
import '../tables/books.dart';

part 'book_dao.g.dart';

@DriftAccessor(tables: [Books])
class BookDao extends DatabaseAccessor<AppDatabase> with _$BookDaoMixin {
  BookDao(super.db);

  Future<List<Book>> getAllBooks() => select(books).get();

  Stream<List<Book>> watchAllBooks() => select(books).watch();

  Future<Book?> getById(String id) =>
      (select(books)..where((b) => b.id.equals(id))).getSingleOrNull();

  Future<void> upsertBook(BooksCompanion entry) =>
      into(books).insertOnConflictUpdate(entry);

  Future<List<Book>> getUnsyncedBooks() =>
      (select(books)..where((b) => b.needsSync.equals(true))).get();
}
```

## 服务层模式（本地优先 + 远程同步）

```dart
// services/book_service.dart
class BookService {
  final BookDao _dao;
  final Dio _dio;

  BookService(this._dao, this._dio);

  /// 获取书籍列表 — 始终从本地读取
  Stream<List<Book>> watchBooks() => _dao.watchAllBooks();

  /// 导入书籍 — 本地处理，无需网络
  Future<Book> importBook(File file) async {
    final metadata = await _parseMetadata(file);
    final book = Book(/* ... */);
    await _dao.upsertBook(book.toCompanion(needsSync: true));
    return book;
  }

  /// 同步到云端 — 仅在有网络时调用
  Future<void> syncToCloud() async {
    final unsynced = await _dao.getUnsyncedBooks();
    if (unsynced.isEmpty) return;
    await _dio.post('/api/sync/push', data: {'books': unsynced});
    for (final book in unsynced) {
      await _dao.upsertBook(book.toCompanion(needsSync: false));
    }
  }
}
```

## Riverpod Provider 模式

```dart
// providers/book_provider.dart
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// 书籍列表 — 监听本地数据库变化（实时更新）
final bookListProvider = StreamProvider<List<Book>>((ref) {
  final service = ref.read(bookServiceProvider);
  return service.watchBooks();
});

/// 单本书籍详情
final bookDetailProvider = FutureProvider.family<Book?, String>((ref, id) {
  final dao = ref.read(bookDaoProvider);
  return dao.getById(id);
});
```

## 页面 Screen 模式

```dart
// features/library/screens/library_screen.dart
class LibraryScreen extends ConsumerWidget {
  const LibraryScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final booksAsync = ref.watch(bookListProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('书库')),
      body: booksAsync.when(
        data: (books) => books.isEmpty
            ? const EmptyLibrary() // "你的阅读之旅，从第一本书开始"
            : GridView.builder(
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 3,
                ),
                itemCount: books.length,
                itemBuilder: (context, index) => BookCard(book: books[index]),
              ),
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, stack) => Center(child: Text('加载失败: $error')),
      ),
    );
  }
}
```

## Gotchas（Claude 常犯错误）

- **build 中发起网络请求**：`ref.read(service).fetchData()` 放在 `build()` 中会导致每次重建都请求，应通过 Provider 管理
- **用 StatefulWidget + setState 管理数据**：服务端数据必须用 Riverpod Provider，`setState` 只用于纯 UI 动画
- **Widget 嵌套过深**：超过 4 层嵌套必须提取为独立 Widget 文件，不要在一个 build 方法中堆叠
- **硬编码颜色**：`Color(0xFF333333)` 是错误的，应使用 `Theme.of(context).colorScheme.primary`
- **硬编码字号**：`fontSize: 14` 是错误的，应使用 `Theme.of(context).textTheme.bodyMedium`
- **使用 dynamic**：`Map<String, dynamic>` 在 fromJson 中可以，但其他地方必须有明确类型
- **忘记 const 构造器**：无状态 Widget 的构造器应加 `const`，如 `const BookCard({super.key})`
- **Provider 中直接 throw**：Provider 错误应通过 AsyncValue.error 自然传播，不要手动 try/catch 后 throw
- **忘记离线标记**：本地写入后必须设置 `needsSync: true`，否则变更不会被同步引擎捕获
- **直接调远程 API**：数据读取始终从本地 Drift DB 读，不要绕过本地直接调 dio

## 禁止事项

- 禁止在 Widget build 方法中直接写网络请求
- 禁止 Widget 嵌套超过 4 层，必须提取子 Widget
- 禁止硬编码颜色/字号，使用 Theme 和 TextTheme
- 禁止使用 dynamic 类型，必须有明确类型声明
- 禁止绕过本地数据库直接读取远程 API（离线优先原则）
- Screen 不超过 300 行，Widget 不超过 200 行
