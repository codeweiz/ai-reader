---
name: backend-patterns
description: FastAPI 后端开发模式模板，包含模块创建、Repository Pattern、依赖注入示例
user-invocable: false
---

# FastAPI 后端开发模式

## 模块创建顺序

新建功能模块（`app/backend/server/src/app/modules/{模块名}/`）时，按以下顺序创建文件：

1. `entity.py` — SQLAlchemy ORM 模型（UUID 主键，`snake_case` 表名）
2. `models.py` — Pydantic 领域模型（业务逻辑层使用）
3. `schemas.py` — 请求/响应 DTO（`{动作}{资源}{Request|Response}` 命名）
4. `repository.py` — 先定义 Protocol 接口，再实现 `Sql{模块}Repository`
5. `service.py` — 业务逻辑编排，依赖 Protocol 而非具体 Repository
6. `routes.py` — HTTP 端点，路由前缀 `/api/{模块名}`
7. `deps.py` — 依赖注入组装链

## Repository Protocol 模式

```python
"""书籍仓储层。"""
from typing import Protocol

from app.modules.book.models import Book


class BookRepository(Protocol):
    """书籍仓储接口。"""

    async def get_by_id(self, book_id: str) -> Book | None: ...
    async def list_by_owner(self, owner_id: str, before: str | None, limit: int) -> list[Book]: ...
    async def save(self, book: Book) -> Book: ...


class SqlBookRepository:
    """基于 SQLAlchemy 的书籍仓储实现。"""

    def __init__(self, session: AsyncSession) -> None:
        self._session = session

    async def get_by_id(self, book_id: str) -> Book | None:
        stmt = select(BookEntity).where(BookEntity.id == book_id)
        result = await self._session.execute(stmt)
        entity = result.scalar_one_or_none()
        return self._to_model(entity) if entity else None
```

## 依赖注入组装（deps.py）

```python
"""书籍模块依赖注入。"""
from fastapi import Depends
from sqlalchemy.ext.asyncio import AsyncSession

from app.common.db import get_db
from app.modules.book.repository import SqlBookRepository
from app.modules.book.service import BookService


def get_book_service(session: AsyncSession = Depends(get_db)) -> BookService:
    """组装书籍服务。"""
    repo = SqlBookRepository(session)
    return BookService(repo)
```

## API 路由模式

```python
"""书籍 API 路由。"""
from fastapi import APIRouter, Depends

from app.modules.book.deps import get_book_service
from app.modules.book.schemas import BookListResponse
from app.modules.book.service import BookService

router = APIRouter(prefix="/api/book", tags=["book"])


@router.get("", response_model=BookListResponse)
async def list_books(
    before: str | None = None,
    limit: int = 20,
    service: BookService = Depends(get_book_service),
) -> BookListResponse:
    """获取书籍列表（游标分页）。"""
    items = await service.list_books(before=before, limit=limit)
    return BookListResponse(items=items)
```

## 云同步 API 模式

后端为客户端提供同步接口，客户端是数据主存储，云端是备份：

```python
@router.post("/api/sync/push", response_model=SyncPushResponse)
async def sync_push(
    changes: SyncPushRequest,  # 客户端变更列表（带时间戳）
    service: SyncService = Depends(get_sync_service),
) -> SyncPushResponse:
    """接收客户端推送的变更。"""
    conflicts = await service.apply_changes(changes)
    return SyncPushResponse(applied=len(changes.items) - len(conflicts), conflicts=conflicts)


@router.get("/api/sync/pull", response_model=SyncPullResponse)
async def sync_pull(
    since: datetime,  # 上次同步时间
    service: SyncService = Depends(get_sync_service),
) -> SyncPullResponse:
    """返回客户端缺失的云端变更。"""
    changes = await service.get_changes_since(since)
    return SyncPullResponse(changes=changes)
```

## Gotchas（Claude 常犯错误）

- **忘记 response_model**：路由装饰器必须声明 `response_model=XxxResponse`，否则返回值不会被序列化校验
- **Service 中直接用 session**：`await self._session.execute(...)` 属于 Repository 的职责，Service 只调用 Repository 方法
- **跨模块导入 entity**：`from app.modules.book.entity import BookEntity` 在其他模块中是非法的，应通过事件或领域模型传递数据
- **遗漏 async**：所有涉及数据库/Redis/HTTP 的方法必须是 `async def`，忘记 async 会导致阻塞事件循环
- **Optional 语法**：Python 3.12+ 使用 `str | None` 而非 `Optional[str]`，后者已被项目禁止
- **构造器注入遗漏**：Service 的依赖必须通过 `__init__` 注入，不要在方法中直接 import 并实例化 Repository
- **游标分页参数**：分页使用 `before` + `limit`，不要用 `page` + `page_size` 的偏移分页
- **迁移缺少 downgrade**：每个 Alembic 迁移必须有对应的 `downgrade()` 能完整回退
- **环境变量前缀**：必须使用 `READER_`（如 `READER_DATABASE_URL`），不要用 `ALBUM_` 或无前缀

## 禁止事项

- entity 文件中不导入 schemas，schemas 不导入 entity
- 禁止在 service 层直接操作 ORM session
- 禁止跨模块直接导入其他模块的 entity 或 repository
- 禁止在路由层编写业务逻辑
- 禁止硬编码配置值，使用 Pydantic Settings
- 禁止裸 `except:`，至少捕获 `Exception` 并记录日志
- 禁止在异步函数中使用阻塞调用
