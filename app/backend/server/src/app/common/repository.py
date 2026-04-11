"""通用泛型仓储层，提供 CRUD、软删除、所有权校验等基础能力。"""

import logging
from datetime import UTC, datetime
from typing import Any, Generic, TypeVar
from uuid import UUID

from sqlalchemy import select
from sqlalchemy.ext.asyncio import AsyncSession
from sqlalchemy.sql import Select

from app.common.db import Base
from app.common.schemas import AppModel
from app.core.exceptions import AuthorizationError

logger = logging.getLogger(__name__)

EntityType = TypeVar("EntityType", bound=Base)
ModelType = TypeVar("ModelType", bound=AppModel)
CreateType = TypeVar("CreateType", bound=AppModel)
UpdateType = TypeVar("UpdateType", bound=AppModel)


class BaseRepository(Generic[EntityType, ModelType, CreateType]):
    """基础泛型仓储，提供 get_by_id / list / create / exists 操作。

    子类必须声明 entity_class 和 model_class 类属性。
    """

    entity_class: type[EntityType]
    model_class: type[ModelType]

    def __init__(self, session: AsyncSession) -> None:
        self._session = session

    def _to_model(self, entity: EntityType) -> ModelType:
        """将 ORM 实体转换为 Pydantic 领域模型。"""
        return self.model_class.model_validate(entity)

    def _to_models(self, entities: list[EntityType]) -> list[ModelType]:
        """批量将 ORM 实体转换为 Pydantic 领域模型。"""
        return [self._to_model(e) for e in entities]

    def _base_query(self) -> Select[tuple[EntityType]]:
        """构造基础查询，子类可覆写以添加全局过滤条件。"""
        return select(self.entity_class)

    async def get_by_id(self, id: UUID) -> ModelType | None:
        """按主键查询实体。

        Args:
            id: 实体 UUID 主键

        Returns:
            对应的领域模型，不存在时返回 None
        """
        stmt = self._base_query().where(self.entity_class.id == id)
        result = await self._session.execute(stmt)
        entity = result.scalar_one_or_none()
        return self._to_model(entity) if entity else None

    async def list(
        self,
        *,
        before: UUID | None = None,
        limit: int = 20,
        order_by: Any | None = None,
    ) -> tuple[list[ModelType], bool]:
        """游标分页查询。

        Args:
            before: 游标，返回此 ID 之前（更早）的记录
            limit: 每页数量
            order_by: 排序字段，默认按 created_at DESC

        Returns:
            (数据列表, 是否还有更多数据)
        """
        stmt = self._base_query()

        if before is not None:
            cursor_stmt = select(self.entity_class.created_at).where(
                self.entity_class.id == before,
            )
            cursor_result = await self._session.execute(cursor_stmt)
            cursor_created_at = cursor_result.scalar_one_or_none()
            if cursor_created_at is not None:
                stmt = stmt.where(
                    self.entity_class.created_at < cursor_created_at,
                )

        if order_by is not None:
            stmt = stmt.order_by(order_by)
        else:
            stmt = stmt.order_by(self.entity_class.created_at.desc())

        stmt = stmt.limit(limit + 1)
        result = await self._session.execute(stmt)
        entities = list(result.scalars().all())

        has_more = len(entities) > limit
        return self._to_models(entities[:limit]), has_more

    async def create(self, data: CreateType, **extra_fields: Any) -> ModelType:
        """创建新实体。

        Args:
            data: 创建数据 DTO
            **extra_fields: 额外字段（如 owner_id、user_id）

        Returns:
            创建后的领域模型
        """
        fields = data.model_dump()
        fields.update(extra_fields)
        entity = self.entity_class(**fields)
        self._session.add(entity)
        await self._session.flush()
        return self._to_model(entity)

    async def exists(self, id: UUID) -> bool:
        """检查指定 ID 的实体是否存在。"""
        stmt = self._base_query().where(self.entity_class.id == id)
        result = await self._session.execute(stmt)
        return result.scalar_one_or_none() is not None


class UpdatableRepository(
    BaseRepository[EntityType, ModelType, CreateType],
    Generic[EntityType, ModelType, CreateType, UpdateType],
):
    """支持更新操作的仓储，继承 BaseRepository。"""

    async def update(
        self,
        id: UUID,
        data: UpdateType,
        **extra_fields: Any,
    ) -> ModelType | None:
        """部分更新实体。

        仅更新 data 中显式设置的字段（exclude_unset=True）。

        Args:
            id: 实体 UUID 主键
            data: 更新数据 DTO
            **extra_fields: 额外字段

        Returns:
            更新后的领域模型，不存在时返回 None
        """
        stmt = self._base_query().where(self.entity_class.id == id)
        result = await self._session.execute(stmt)
        entity = result.scalar_one_or_none()
        if entity is None:
            return None

        update_fields = data.model_dump(exclude_unset=True)
        update_fields.update(extra_fields)
        for key, value in update_fields.items():
            setattr(entity, key, value)

        await self._session.flush()
        await self._session.refresh(entity)
        return self._to_model(entity)


class SoftDeleteRepository(
    UpdatableRepository[EntityType, ModelType, CreateType, UpdateType],
    Generic[EntityType, ModelType, CreateType, UpdateType],
):
    """支持软删除的仓储，自动过滤已删除记录。

    要求 entity_class 使用 SoftDeleteMixin。
    """

    def _base_query(self) -> Select[tuple[EntityType]]:
        """覆写基础查询，自动排除已软删除的记录。"""
        return select(self.entity_class).where(
            self.entity_class.deleted_at.is_(None),  # type: ignore[attr-defined]
        )

    async def soft_delete(self, id: UUID) -> bool:
        """软删除实体（设置 deleted_at 时间戳）。

        Args:
            id: 实体 UUID 主键

        Returns:
            是否成功删除（实体存在且未被删除则为 True）
        """
        stmt = self._base_query().where(self.entity_class.id == id)
        result = await self._session.execute(stmt)
        entity = result.scalar_one_or_none()
        if entity is None:
            return False
        entity.deleted_at = datetime.now(UTC)  # type: ignore[attr-defined]
        await self._session.flush()
        return True

    async def get_by_id_including_deleted(self, id: UUID) -> ModelType | None:
        """按主键查询实体，包含已软删除的记录。"""
        stmt = select(self.entity_class).where(self.entity_class.id == id)
        result = await self._session.execute(stmt)
        entity = result.scalar_one_or_none()
        return self._to_model(entity) if entity else None


class OwnedRepositoryMixin(Generic[EntityType, ModelType]):
    """所有权 Mixin，为带有 owner/user 字段的仓储提供按用户过滤能力。

    与 BaseRepository 配合使用（MRO 中需有 BaseRepository）。
    业务仓储示例：
        class BookRepository(
            SoftDeleteRepository[BookEntity, Book, BookCreate, BookUpdate],
            OwnedRepositoryMixin[BookEntity, Book],
        ):
            entity_class = BookEntity
            model_class = Book
            owner_field = "owner_id"
    """

    entity_class: type[EntityType]
    owner_field: str = "user_id"

    def _base_query(self) -> Select[tuple[EntityType]]:
        """由 BaseRepository 或 SoftDeleteRepository 提供。"""
        ...

    def _to_model(self, entity: EntityType) -> ModelType:
        """由 BaseRepository 提供。"""
        ...

    def _to_models(self, entities: list[EntityType]) -> list[ModelType]:
        """由 BaseRepository 提供。"""
        ...

    def _owned_query(self, user_id: UUID) -> Select[tuple[EntityType]]:
        """在基础查询上添加所有权过滤。"""
        col = getattr(self.entity_class, self.owner_field)
        return self._base_query().where(col == user_id)

    async def get_by_id_for_user(
        self,
        id: UUID,
        user_id: UUID,
    ) -> ModelType | None:
        """按主键和用户 ID 查询实体。"""
        col = getattr(self.entity_class, self.owner_field)
        stmt = self._base_query().where(
            self.entity_class.id == id,
            col == user_id,
        )
        result = await self._session.execute(stmt)  # type: ignore[attr-defined]
        entity = result.scalar_one_or_none()
        return self._to_model(entity) if entity else None

    async def list_for_user(
        self,
        user_id: UUID,
        *,
        before: UUID | None = None,
        limit: int = 20,
    ) -> tuple[list[ModelType], bool]:
        """按用户 ID 游标分页查询。"""
        stmt = self._owned_query(user_id)

        if before is not None:
            cursor_stmt = select(self.entity_class.created_at).where(
                self.entity_class.id == before,
            )
            result = await self._session.execute(cursor_stmt)  # type: ignore[attr-defined]
            cursor_created_at = result.scalar_one_or_none()
            if cursor_created_at is not None:
                stmt = stmt.where(
                    self.entity_class.created_at < cursor_created_at,
                )

        stmt = stmt.order_by(self.entity_class.created_at.desc())
        stmt = stmt.limit(limit + 1)

        result = await self._session.execute(stmt)  # type: ignore[attr-defined]
        entities = list(result.scalars().all())

        has_more = len(entities) > limit
        return self._to_models(entities[:limit]), has_more

    async def soft_delete_for_user(self, id: UUID, user_id: UUID) -> bool:
        """验证所有权后软删除实体。

        Raises:
            AuthorizationError: 实体存在但不属于该用户
        """
        # 先用不含所有权过滤的基础查询查找实体
        stmt = self._base_query().where(self.entity_class.id == id)
        result = await self._session.execute(stmt)  # type: ignore[attr-defined]
        entity = result.scalar_one_or_none()
        if entity is None:
            return False

        if getattr(entity, self.owner_field) != user_id:
            raise AuthorizationError("无权操作此资源")

        entity.deleted_at = datetime.now(UTC)  # type: ignore[attr-defined]
        await self._session.flush()  # type: ignore[attr-defined]
        return True
