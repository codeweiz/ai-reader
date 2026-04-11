# 引擎层基础设施 + 业务开发计划

## Context

实体模型已就绪（后端 9 模块 17 Entity + 客户端 9 张 Drift 表）。在写任何业务代码之前，先搭建可复用的引擎层基础设施，确保：
- 类似 Spring JPA 的 BaseRepository，封装 CRUD，业务代码不出现重复 SQL
- 声明式而非指令式 — 业务 Repository/DAO 只声明类型，继承通用操作
- 引擎代码与业务代码严格分离
- 设计模式保证可扩展性、灵活性

---

## 整体结构

```
阶段 1: 引擎层（本次重点）
  ├── 后端 common/ — BaseRepository, ServiceMixin, Auth, Events, Pagination
  └── 客户端 engine/ — CrudMixin, SoftDeleteMixin, SyncMixin, DAO Provider 工厂

阶段 2: 业务层（引擎就绪后）
  ├── 后端 modules/ — 各模块声明式 Repository + Service + Routes
  └── 客户端 daos/ — 各 DAO 混入引擎 Mixin + 业务专属查询
```

---

## 阶段 1A: 后端引擎层

### 1. `common/schemas.py` — 基础模型 (~40 行)

**文件**: `app/backend/server/src/app/common/schemas.py`

```python
class AppModel(BaseModel):
    """所有领域模型的基类，启用 ORM → Pydantic 自动转换。"""
    model_config = {"from_attributes": True}

T = TypeVar("T")

class PaginatedResponse(BaseModel, Generic[T]):
    """统一的游标分页响应包装。"""
    items: list[T]
    has_more: bool
```

**价值**: 消除每个模块 schemas.py 重复写 `model_config = {"from_attributes": True}`。`PaginatedResponse[BookResponse]` 统一所有列表端点的响应格式。

---

### 2. `common/repository.py` — 泛型仓储引擎 (~250 行) ★ 核心

**文件**: `app/backend/server/src/app/common/repository.py`

**设计**: 三层继承 + 所有权 Mixin，覆盖项目中 4 类实体：

| 实体类别 | 示例 | 使用的基类 |
|---------|------|-----------|
| A: 有所有者 + 软删除 | Book, Note, Bookmark, ReadingProgress | `SoftDeleteRepository` + `OwnedRepositoryMixin` |
| B: 有所有者, 无软删除 | Conversation, ThemeCard | `UpdatableRepository` + `OwnedRepositoryMixin` |
| C: 子实体 | BookChapter, Message | `BaseRepository` (只读/创建) |
| D: 特殊 | User | `UpdatableRepository` (自定义查询) |

#### 层级设计

```python
# 第一层：基础 CRUD（get_by_id, list 分页, create, exists）
class BaseRepository(Generic[EntityType, ModelType, CreateType]):
    entity_class: type[EntityType]   # 子类声明
    model_class: type[ModelType]     # 子类声明

    def __init__(self, session: AsyncSession)
    def _to_model(self, entity) -> ModelType        # model_class.model_validate(entity)
    def _to_models(self, entities) -> list[ModelType]
    def _base_query(self) -> Select                  # 可覆写的基础查询（Hook）

    async def get_by_id(self, id: UUID) -> ModelType | None
    async def list(self, *, before: UUID | None, limit: int = 20, order_by=None) -> tuple[list[ModelType], bool]
    async def create(self, data: CreateType, **extra_fields) -> ModelType
    async def exists(self, id: UUID) -> bool

# 第二层：增加 update（排除 append-only 实体如 Message）
class UpdatableRepository(BaseRepository, Generic[..., UpdateType]):
    async def update(self, id: UUID, data: UpdateType, **extra_fields) -> ModelType | None
        # 只更新 data.model_dump(exclude_unset=True) 中的字段

# 第三层：增加软删除（自动过滤 deleted_at）
class SoftDeleteRepository(UpdatableRepository):
    def _base_query(self) -> Select:
        # 覆写：WHERE deleted_at IS NULL（所有查询自动排除已删除）

    async def soft_delete(self, id: UUID) -> bool
        # 设 deleted_at = now()

    async def get_by_id_including_deleted(self, id: UUID) -> ModelType | None
        # 不过滤 deleted_at（同步/恢复场景使用）
```

#### 所有权 Mixin（正交组合）

```python
class OwnedRepositoryMixin(Generic[EntityType, ModelType]):
    """按用户过滤的查询。与任何层级组合使用。"""
    owner_field: str = "user_id"  # BookEntity 覆写为 "owner_id"

    async def get_by_id_for_user(self, id: UUID, user_id: UUID) -> ModelType | None
    async def list_for_user(self, user_id: UUID, *, before, limit) -> tuple[list[ModelType], bool]
    async def soft_delete_for_user(self, id: UUID, user_id: UUID) -> bool
        # 验证所有权，不匹配抛 AuthorizationError
```

#### 游标分页实现

```python
# 在 BaseRepository.list() 中：
# 1. 子查询获取 cursor 的 created_at: SELECT created_at FROM entity WHERE id = :before
# 2. 主查询: WHERE created_at < cursor_created_at ORDER BY created_at DESC LIMIT limit+1
# 3. has_more = len(results) > limit, 返回 results[:limit]
```

#### 业务代码示例 — BookRepository（对比）

**没有引擎层 (~200 行手写 SQL)**:
```python
class SqlBookRepository:
    def __init__(self, session): ...
    def _to_model(self, entity): return Book.model_validate(entity)
    async def get_by_id(self, id): ...  # 手写 select + where + deleted_at filter
    async def list_by_owner(self, owner_id, before, limit): ...  # 手写分页
    async def create(self, data, owner_id): ...  # 手写 insert
    async def update(self, id, data): ...  # 手写 partial update
    async def soft_delete(self, id): ...  # 手写 set deleted_at
```

**有引擎层 (~30 行声明式)**:
```python
class BookRepository(
    SoftDeleteRepository[BookEntity, Book, BookCreate, BookUpdate],
    OwnedRepositoryMixin[BookEntity, Book],
):
    entity_class = BookEntity
    model_class = Book
    owner_field = "owner_id"

    # 只写业务专属查询
    async def search_by_title(self, user_id, query, *, limit=20) -> list[Book]:
        stmt = self._owned_query(user_id).where(BookEntity.title.ilike(f"%{query}%"))...
```

**9 个模块预计节省 ~1500 行重复代码。**

---

### 3. `common/service.py` — 服务工具 Mixin (~40 行)

**文件**: `app/backend/server/src/app/common/service.py`

```python
class ServiceMixin:
    """服务层通用工具。不是泛型基类（服务逻辑变化太大），而是 Mixin。"""

    @staticmethod
    def _get_or_raise(item: T | None, *, message: str = "资源不存在") -> T:
        """非空校验，None 则抛 NotFoundError。"""

    @staticmethod
    def _verify_owner(entity_owner_id: UUID, current_user_id: UUID, *, message="无权操作此资源"):
        """所有权校验，不匹配抛 AuthorizationError。"""
```

**设计决策**: Service 不做泛型基类。因为 UserService.register() 和 BookService.create_book() 的业务逻辑差异太大。Mixin 只提取两个最高频的模式（get-or-raise 和 ownership check），不约束业务逻辑。

---

### 4. `common/auth.py` — 认证引擎 (~80 行)

**文件**: `app/backend/server/src/app/common/auth.py`

依赖已就绪：`python-jose[cryptography]` + `passlib[bcrypt]` 在 pyproject.toml。

```python
_pwd_context = CryptContext(schemes=["bcrypt"], deprecated="auto")
_ALGORITHM = "HS256"

def hash_password(plain: str) -> str
def verify_password(plain: str, hashed: str) -> bool
def create_access_token(user_id: UUID, settings: Settings | None = None) -> str
def decode_access_token(token: str, settings: Settings | None = None) -> UUID
async def get_current_user_id(authorization: str = Header(...)) -> UUID
    # 从 "Bearer <token>" 解析 user_id，失败抛 AuthenticationError
```

- 读取 `Settings.SECRET_KEY` 和 `Settings.ACCESS_TOKEN_EXPIRE_MINUTES` (core/config.py:22-23)
- `get_current_user_id` 作为 FastAPI `Depends()` 注入到所有认证端点

---

### 5. `common/route_helpers.py` — 路由工具 (~30 行)

**文件**: `app/backend/server/src/app/common/route_helpers.py`

```python
@dataclass
class PaginationParams:
    before: uuid.UUID | None
    limit: int

def pagination_params(
    before: UUID | None = Query(None, description="上一页最后一条的 ID"),
    limit: int = Query(20, ge=1, le=100, description="每页数量"),
) -> PaginationParams:
    """FastAPI 依赖：统一分页查询参数。"""
```

**使用**:
```python
@router.get("", response_model=PaginatedResponse[BookResponse])
async def list_books(
    user_id: UUID = Depends(get_current_user_id),
    pagination: PaginationParams = Depends(pagination_params),
    service: BookService = Depends(get_book_service),
):
    items, has_more = await service.list_books(user_id, before=pagination.before, limit=pagination.limit)
    return PaginatedResponse(items=[BookResponse.model_validate(b) for b in items], has_more=has_more)
```

---

### 6. `common/events.py` — 领域事件总线 (~60 行)

**文件**: `app/backend/server/src/app/common/events.py`

```python
@dataclass(frozen=True)
class DomainEvent:
    """所有领域事件的基类。"""

class EventBus:
    """进程内异步 pub/sub，事件在同一事务内顺序执行。"""
    def subscribe(self, event_type: type[DomainEvent], handler: EventHandler)
    async def publish(self, event: DomainEvent)

def get_event_bus() -> EventBus:  # 全局单例
def reset_event_bus()             # 测试重置
```

**用途**: 模块间松耦合通信。例如删除书籍时，笔记模块通过事件监听自动级联软删除：

```python
# modules/book/events.py
@dataclass(frozen=True)
class BookDeleted(DomainEvent):
    book_id: UUID; user_id: UUID

# modules/book/service.py — 发布
await self._event_bus.publish(BookDeleted(book_id=book_id, user_id=user_id))

# modules/note/service.py — 订阅（应用启动时注册）
async def _on_book_deleted(event: BookDeleted):
    await note_repo.soft_delete_by_book(event.book_id)
```

---

### 7. 测试工具

**文件**: `tests/helpers.py` (~40 行)

```python
def make_uuid() -> uuid.UUID
def make_entity_dict(**overrides) -> dict  # 含 id, created_at, updated_at 默认值
```

**更新**: `tests/conftest.py` — 追加 `event_bus` fixture

---

### 后端引擎文件清单

| 文件 | 类型 | 行数 | 职责 |
|------|------|------|------|
| `common/schemas.py` | 新建 | ~40 | AppModel, PaginatedResponse |
| `common/repository.py` | 新建 | ~250 | BaseRepository, UpdatableRepository, SoftDeleteRepository, OwnedRepositoryMixin |
| `common/service.py` | 新建 | ~40 | ServiceMixin |
| `common/auth.py` | 新建 | ~80 | JWT + 密码工具 |
| `common/route_helpers.py` | 新建 | ~30 | PaginationParams |
| `common/events.py` | 新建 | ~60 | EventBus, DomainEvent |
| `tests/helpers.py` | 新建 | ~40 | 测试工具函数 |
| `tests/conftest.py` | 修改 | +5 | event_bus fixture |
| **合计** | **7 新建 + 1 修改** | **~540** | |

**测试文件** (每个引擎组件一个测试):

| 测试文件 | 验证内容 |
|---------|---------|
| `tests/unit/common/test_schemas.py` | AppModel from_attributes, PaginatedResponse 序列化 |
| `tests/unit/common/test_repository.py` | BaseRepository CRUD + 分页 + SoftDelete + Owned（用真实 DB） |
| `tests/unit/common/test_service.py` | _get_or_raise, _verify_owner |
| `tests/unit/common/test_auth.py` | 密码哈希往返, Token 创建/解码, 过期拒绝 |
| `tests/unit/common/test_route_helpers.py` | PaginationParams 默认值/边界 |
| `tests/unit/common/test_events.py` | EventBus subscribe/publish, 异常传播 |

---

## 阶段 1B: 客户端引擎层

### 设计思路

Drift 的 `@DriftAccessor` + codegen 模型限制了传统 OOP 继承。经分析，最佳方案是 **接口 + Mixin**:
- 表定义类实现接口（`SoftDeletable`, `Syncable`）— 声明类型契约
- DAO 混入通用 Mixin（`CrudMixin`, `SoftDeleteMixin`, `SyncMixin`）— 获得通用操作
- 业务 DAO 只写业务专属查询

### 1. 表接口 — `lib/database/engine/table_interfaces.dart` (~20 行)

```dart
/// 文本主键
abstract class HasId { TextColumn get id; }

/// 时间戳
abstract class HasTimestamps {
  DateTimeColumn get createdAt;
  DateTimeColumn get updatedAt;
}

/// 软删除
abstract class SoftDeletable { DateTimeColumn get deletedAt; }

/// 同步标记
abstract class Syncable { BoolColumn get needsSync; }
```

**现有表修改 — 每个表加一行 `implements`**:
```dart
// Before: class Books extends Table { ... }
// After:  class Books extends Table implements HasId, HasTimestamps, SoftDeletable, Syncable { ... }
// BookChapters: implements HasId, HasTimestamps, Syncable（无 SoftDeletable）
```

### 2. CrudMixin — `lib/database/engine/base_dao_mixin.dart` (~50 行)

```dart
/// 通用 CRUD 操作。业务 DAO 混入后获得:
/// getById, getAll, watchAll, upsert, replaceEntry, hardDeleteById
mixin CrudMixin<T extends Table, D extends DataClass>
    on DatabaseAccessor<AppDatabase> {

  /// 子类必须实现：返回具体表引用（如 `books`）
  TableInfo<T, D> get tableRef;

  /// 子类必须实现：列访问器
  GeneratedColumn<String> Function(T tbl) get idColumn;
  GeneratedColumn<DateTime> Function(T tbl) get updatedAtColumn;

  Future<D?> getById(String id) { ... }
  Future<List<D>> getAll() { ... }         // ORDER BY updatedAt DESC
  Stream<List<D>> watchAll() { ... }
  Future<void> upsert(Insertable<D> entry) { ... }  // insertOnConflictUpdate
  Future<bool> replaceEntry(Insertable<D> entry) { ... }
  Future<int> hardDeleteById(String id) { ... }
}
```

### 3. SoftDeleteMixin — `lib/database/engine/soft_delete_mixin.dart` (~40 行)

```dart
/// 软删除操作。业务 DAO 混入后获得:
/// softDelete, selectActive, getAllActive, watchAllActive
mixin SoftDeleteMixin<T extends Table, D extends DataClass>
    on CrudMixin<T, D> {

  GeneratedColumn<DateTime> Function(T tbl) get deletedAtColumn;
  GeneratedColumn<bool> Function(T tbl) get needsSyncColumn;

  /// 软删除：设 deletedAt=now, needsSync=true
  Future<int> softDelete(String id) { ... }

  /// 构建排除已删除行的查询（业务查询的起点）
  SimpleSelectStatement<T, D> selectActive() {
    return select(tableRef)..where((t) => deletedAtColumn(t).isNull());
  }

  Future<List<D>> getAllActive() { ... }   // selectActive + ORDER BY
  Stream<List<D>> watchAllActive() { ... }
}
```

### 4. SyncMixin — `lib/database/engine/sync_mixin.dart` (~40 行)

```dart
/// 同步操作。业务 DAO 混入后获得:
/// getUnsynced, markSynced, markAllSynced
mixin SyncMixin<T extends Table, D extends DataClass>
    on CrudMixin<T, D> {

  GeneratedColumn<bool> Function(T tbl) get needsSyncColumn;

  Future<List<D>> getUnsynced({int? limit}) { ... }
  Future<int> markSynced(String id) { ... }          // needsSync = false
  Future<void> markAllSynced(List<String> ids) { ... } // 批量
}
```

### 5. 业务 DAO 示例（对比）

**没有引擎层 (~70 行手写)**:
```dart
class BookmarkDao extends DatabaseAccessor<AppDatabase> with _$BookmarkDaoMixin {
  Future<List<BookmarkEntry>> getAllBookmarks() { /* 手写 select + orderBy */ }
  Stream<List<BookmarkEntry>> watchAllBookmarks() { /* 重复 */ }
  Future<BookmarkEntry?> getBookmarkById(String id) { /* 手写 where */ }
  Future<void> insertBookmark(BookmarksCompanion entry) { /* 手写 insert */ }
  Future<bool> updateBookmark(BookmarkEntry entry) { /* 手写 update */ }
  Future<int> deleteBookmark(String id) { /* 手写 delete */ }
  Future<List<BookmarkEntry>> getUnsyncedBookmarks() { /* 手写 where */ }
  // 还没写 softDelete, watchActive, markSynced...
}
```

**有引擎层 (~25 行声明式)**:
```dart
@DriftAccessor(tables: [Bookmarks])
class BookmarkDao extends DatabaseAccessor<AppDatabase>
    with _$BookmarkDaoMixin,
         CrudMixin<Bookmarks, BookmarkEntry>,
         SoftDeleteMixin<Bookmarks, BookmarkEntry>,
         SyncMixin<Bookmarks, BookmarkEntry> {

  BookmarkDao(super.db);

  // ---- 引擎接线（每个 DAO 一次性声明）----
  @override TableInfo<Bookmarks, BookmarkEntry> get tableRef => bookmarks;
  @override get idColumn => (t) => t.id;
  @override get updatedAtColumn => (t) => t.updatedAt;
  @override get deletedAtColumn => (t) => t.deletedAt;
  @override get needsSyncColumn => (t) => t.needsSync;

  // ---- 只写业务专属查询 ----
  Future<List<BookmarkEntry>> getBookmarksByBookId(String bookId) {
    return (selectActive()
          ..where((b) => b.bookId.equals(bookId))
          ..orderBy([(b) => OrderingTerm.asc(b.position)])).get();
  }

  Stream<List<BookmarkEntry>> watchBookmarksByBookId(String bookId) { ... }
}
```

**继承的方法（无需手写）**: `getById`, `getAll`, `watchAll`, `upsert`, `replaceEntry`, `hardDeleteById`, `softDelete`, `selectActive`, `getAllActive`, `watchAllActive`, `getUnsynced`, `markSynced`, `markAllSynced` — 共 13 个方法。

**BookChapter（无软删除）只混入 CrudMixin + SyncMixin，不混入 SoftDeleteMixin。**

### 6. 现有 BookDao 迁移

将现有 `book_dao.dart` 重构为引擎模式：

| 旧方法 | 新方法（继承） | 变化 |
|--------|--------------|------|
| `getAllBooks()` | `getAllActive()` | 修正：现在正确过滤软删除 |
| `watchAllBooks()` | `watchAllActive()` | 同上 |
| `getBookById(id)` | `getById(id)` | 简化 |
| `insertBook(companion)` | `upsert(companion)` | 简化 |
| `updateBook(entry)` | `replaceEntry(entry)` | 简化 |
| `deleteBook(id)` | `softDelete(id)` | 语义修正：从硬删除改为软删除 |
| `getUnsyncedBooks()` | `getUnsynced()` | 简化 |
| `getBooksByCategory()` | 保留（业务专属） | 使用 `selectActive()` 替代 `select(books)` |
| `searchBooks()` | 保留（业务专属） | 使用 `selectActive()` 替代 `select(books)` |

### 7. Provider 工厂 — `lib/providers/engine/dao_providers.dart` (~10 行)

```dart
/// 泛型 DAO Provider 工厂，消除重复的 Provider 定义
Provider<T> daoProvider<T>(T Function(AppDatabase) factory) {
  return Provider<T>((ref) => factory(ref.watch(databaseProvider)));
}
```

**使用** (一行一个 DAO):
```dart
final bookDaoProvider = daoProvider(BookDao.new);
final bookmarkDaoProvider = daoProvider(BookmarkDao.new);
final noteDaoProvider = daoProvider(NoteDao.new);
// ... 每个 DAO 一行
```

### 8. 测试工具 — `test/database/engine/test_helpers.dart` (~80 行)

```dart
AppDatabase createTestDatabase() => AppDatabase(NativeDatabase.memory());

BooksCompanion testBook({ String id = 'test-book-1', ... }) { ... }
BookmarksCompanion testBookmark({ ... }) { ... }
NotesCompanion testNote({ ... }) { ... }
// ... 每个表一个工厂函数
```

### 客户端引擎文件清单

| 文件 | 类型 | 行数 | 职责 |
|------|------|------|------|
| `lib/database/engine/table_interfaces.dart` | 新建 | ~20 | HasId, HasTimestamps, SoftDeletable, Syncable |
| `lib/database/engine/base_dao_mixin.dart` | 新建 | ~50 | CrudMixin |
| `lib/database/engine/soft_delete_mixin.dart` | 新建 | ~40 | SoftDeleteMixin |
| `lib/database/engine/sync_mixin.dart` | 新建 | ~40 | SyncMixin |
| `lib/providers/engine/dao_providers.dart` | 新建 | ~10 | daoProvider 工厂 |
| `test/database/engine/test_helpers.dart` | 新建 | ~80 | 内存 DB 工厂 + 测试数据工厂 |
| `lib/database/tables/*.dart` (9 个) | 修改 | 每个+1行 | 添加 implements 接口 |
| `lib/database/daos/book_dao.dart` | 修改 | 重构 | 迁移到引擎 Mixin |
| `lib/providers/database_provider.dart` | 修改 | 重构 | 使用 daoProvider 工厂 |
| **合计** | **6 新建 + 11 修改** | **~240** | |

**测试文件**:

| 测试文件 | 验证内容 |
|---------|---------|
| `test/database/engine/crud_mixin_test.dart` | getById, getAll, watchAll, upsert, hardDelete（通过 BookDao 验证） |
| `test/database/engine/soft_delete_mixin_test.dart` | softDelete 设置 deletedAt+needsSync, getAllActive 排除已删除, selectActive 可组合 |
| `test/database/engine/sync_mixin_test.dart` | getUnsynced, markSynced, markAllSynced |
| `test/database/daos/book_dao_test.dart` | 更新现有测试适配新 API（getAllBooks → getAllActive 等） |

---

## 阶段 2: 业务层开发（引擎就绪后）

引擎搭好后，每个业务模块的工作量大幅减少：

### 后端业务模块（每个模块 ~150 行源码）

```
modules/xxx/
  models.py      — 领域模型（继承 AppModel）~80 行
  schemas.py     — 请求/响应 DTO ~60 行
  repository.py  — 声明式仓储（继承引擎基类）~30 行
  service.py     — 业务逻辑（混入 ServiceMixin）~150 行
  routes.py      — HTTP 端点 ~120 行
  deps.py        — DI 组装 ~20 行
```

### 客户端业务 DAO（每个 DAO ~25 行源码）

混入引擎 Mixin + 只写业务专属查询。

### 开发顺序（引擎就绪后）

1. **User 模块** — 认证基础，其他模块依赖
2. **Book + Reading + Note 模块** — 并行开发，核心阅读体验
3. **剩余模块** — knowledge, conversation, creation, plugin
4. **同步引擎** — 客户端 SyncEngine + 服务端 sync service

---

## 执行策略

### 阶段 1（引擎层）— 并行启动

**backend-dev agent**: 后端引擎 6 个文件 + 6 个测试
- `common/schemas.py` → `common/repository.py` → `common/service.py` → `common/auth.py` → `common/route_helpers.py` → `common/events.py`

**mobile-dev agent**: 客户端引擎 6 个文件 + 表接口修改 + BookDao 迁移 + 测试
- 引擎 Mixin → 表 implements → BookDao 重构 → Provider 工厂 → 测试工具

两个 agent 完全独立，可同时启动。

### 阶段 2（业务层）— 引擎完成后

**backend-dev agent x3**: User 模块（先）→ Book/Reading/Note（并行）
**mobile-dev agent**: 8 个新 DAO（全部使用引擎 Mixin）+ Service + Provider

---

## 验证方式

### 后端引擎验证
```bash
cd app/backend/server
# 运行引擎层测试
pytest tests/unit/common/ -v
# 关键验证点：
# - BaseRepository.list() 游标分页正确
# - SoftDeleteRepository 自动过滤 deleted_at
# - OwnedRepositoryMixin 所有权校验 + AuthorizationError
# - Auth Token 创建/解码往返
# - EventBus 发布/订阅 + 异常传播
```

### 客户端引擎验证
```bash
cd app/frontend/mobile
# 重新生成代码（BookDao 改了签名）
dart run build_runner build --delete-conflicting-outputs
# 运行引擎测试
flutter test test/database/engine/
# 运行 BookDao 迁移后的测试
flutter test test/database/daos/book_dao_test.dart
# 关键验证点：
# - CrudMixin 的 getById/upsert/hardDelete
# - SoftDeleteMixin 的 softDelete 设置 deletedAt + needsSync
# - SyncMixin 的 getUnsynced/markSynced
# - BookDao 现有测试全部通过（适配新 API）
```

---

## 关键文件引用

| 文件 | 引擎层读取/依赖 |
|------|----------------|
| `app/backend/server/src/app/common/db.py` | Base, UUIDMixin, TimestampMixin, SoftDeleteMixin, get_db |
| `app/backend/server/src/app/core/config.py` | Settings (SECRET_KEY, ACCESS_TOKEN_EXPIRE_MINUTES) |
| `app/backend/server/src/app/core/exceptions.py` | AppError, NotFoundError, AuthenticationError, AuthorizationError |
| `app/backend/server/tests/conftest.py` | async_session fixture |
| `app/frontend/mobile/lib/database/database.dart` | AppDatabase |
| `app/frontend/mobile/lib/database/daos/book_dao.dart` | 迁移目标 |
| `app/frontend/mobile/test/database/daos/book_dao_test.dart` | 测试迁移目标 |
| `app/frontend/mobile/lib/providers/database_provider.dart` | 改用 daoProvider 工厂 |

## 设计决策记录

| 决策 | 选择 | 理由 |
|------|------|------|
| Repository: Protocol vs 泛型基类 | 泛型基类 | 避免 15+ 个相同签名的 Protocol 定义；基类本身就是契约 |
| Repository 层级 | Base → Updatable → SoftDelete | Message 是 append-only (无 update)，Conversation 无软删除；三层精确匹配实体类型 |
| OwnedMixin vs 第四层继承 | Mixin | 所有权与 CRUD 正交；BookChapter 不需要用户过滤；Mixin 可与任何层组合 |
| Service: 泛型基类 vs Mixin | Mixin | 服务逻辑差异太大，泛型基类会过度约束；Mixin 只提取高频模式 |
| 客户端 DAO: 继承 vs Mixin | Mixin | Drift @DriftAccessor codegen 不支持传统继承；Mixin 与 codegen 兼容 |
| 客户端 Domain Model: freezed vs Drift 原生 | Drift 原生 | pubspec 无 freezed 依赖；BookDao 直接使用 Drift 生成类型；不引入额外映射层 |
| 事件系统: 进程内 vs 外部队列 | 进程内 | 跨模块通信在同一事务内（级联删除等）；后续可换 Celery/Redis |
