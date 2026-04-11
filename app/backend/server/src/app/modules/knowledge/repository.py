"""知识模块仓储层，提供知识关联和主题卡片的数据持久化操作。"""

import logging
from uuid import UUID

from sqlalchemy import select

from app.common.repository import (
    BaseRepository,
    OwnedRepositoryMixin,
    UpdatableRepository,
)
from app.modules.knowledge.entity import KnowledgeLinkEntity
from app.modules.knowledge.entity_theme_card import ThemeCardEntity
from app.modules.knowledge.entity_theme_card_item import ThemeCardItemEntity
from app.modules.knowledge.models import (
    KnowledgeLink,
    KnowledgeLinkCreate,
    ThemeCard,
    ThemeCardCreate,
    ThemeCardItem,
    ThemeCardItemCreate,
    ThemeCardUpdate,
)

logger = logging.getLogger(__name__)


# 知识关联需要一个占位 Update 类型，因为 UpdatableRepository 需要 4 个泛型参数
# KnowledgeLink 不支持更新，但 OwnedRepositoryMixin 需要配合 UpdatableRepository
class _KnowledgeLinkUpdate:
    """占位更新类型（知识关联不支持更新）。"""

    pass


class KnowledgeLinkRepository(
    UpdatableRepository[
        KnowledgeLinkEntity,
        KnowledgeLink,
        KnowledgeLinkCreate,
        _KnowledgeLinkUpdate,  # type: ignore[type-var]
    ],
    OwnedRepositoryMixin[KnowledgeLinkEntity, KnowledgeLink],
):
    """知识关联仓储，支持所有权过滤。"""

    entity_class = KnowledgeLinkEntity
    model_class = KnowledgeLink

    async def list_by_source(
        self,
        user_id: UUID,
        source_type: str,
        source_id: UUID,
        *,
        before: UUID | None = None,
        limit: int = 20,
    ) -> tuple[list[KnowledgeLink], bool]:
        """按源资源查询关联列表（游标分页）。

        Args:
            user_id: 用户 UUID
            source_type: 源资源类型
            source_id: 源资源 UUID
            before: 游标 ID
            limit: 每页数量

        Returns:
            (关联列表, 是否还有更多)
        """
        stmt = self._owned_query(user_id).where(
            self.entity_class.source_type == source_type,
            self.entity_class.source_id == source_id,
        )

        if before is not None:
            cursor_stmt = select(self.entity_class.created_at).where(
                self.entity_class.id == before,
            )
            result = await self._session.execute(cursor_stmt)
            cursor_created_at = result.scalar_one_or_none()
            if cursor_created_at is not None:
                stmt = stmt.where(
                    self.entity_class.created_at < cursor_created_at,
                )

        stmt = stmt.order_by(self.entity_class.created_at.desc())
        stmt = stmt.limit(limit + 1)

        result = await self._session.execute(stmt)
        entities = list(result.scalars().all())

        has_more = len(entities) > limit
        return self._to_models(entities[:limit]), has_more

    async def delete(self, id: UUID) -> bool:
        """硬删除知识关联（无软删除）。

        Args:
            id: 关联 UUID

        Returns:
            是否成功删除
        """
        stmt = self._base_query().where(self.entity_class.id == id)
        result = await self._session.execute(stmt)
        entity = result.scalar_one_or_none()
        if entity is None:
            return False
        await self._session.delete(entity)
        await self._session.flush()
        return True


class ThemeCardRepository(
    UpdatableRepository[
        ThemeCardEntity,
        ThemeCard,
        ThemeCardCreate,
        ThemeCardUpdate,
    ],
    OwnedRepositoryMixin[ThemeCardEntity, ThemeCard],
):
    """主题卡片仓储，支持更新和所有权过滤。"""

    entity_class = ThemeCardEntity
    model_class = ThemeCard


class ThemeCardItemRepository(
    BaseRepository[ThemeCardItemEntity, ThemeCardItem, ThemeCardItemCreate],
):
    """主题卡片条目仓储，仅支持创建和查询。"""

    entity_class = ThemeCardItemEntity
    model_class = ThemeCardItem

    async def list_by_card(
        self,
        theme_card_id: UUID,
        *,
        before: UUID | None = None,
        limit: int = 50,
    ) -> tuple[list[ThemeCardItem], bool]:
        """按主题卡片查询条目列表（游标分页）。

        Args:
            theme_card_id: 主题卡片 UUID
            before: 游标 ID
            limit: 每页数量

        Returns:
            (条目列表, 是否还有更多)
        """
        stmt = self._base_query().where(
            self.entity_class.theme_card_id == theme_card_id,
        )

        if before is not None:
            cursor_stmt = select(self.entity_class.created_at).where(
                self.entity_class.id == before,
            )
            result = await self._session.execute(cursor_stmt)
            cursor_created_at = result.scalar_one_or_none()
            if cursor_created_at is not None:
                stmt = stmt.where(
                    self.entity_class.created_at < cursor_created_at,
                )

        stmt = stmt.order_by(self.entity_class.sort_order.asc())
        stmt = stmt.limit(limit + 1)

        result = await self._session.execute(stmt)
        entities = list(result.scalars().all())

        has_more = len(entities) > limit
        return self._to_models(entities[:limit]), has_more

    async def delete(self, id: UUID) -> bool:
        """硬删除条目。

        Args:
            id: 条目 UUID

        Returns:
            是否成功删除
        """
        stmt = self._base_query().where(self.entity_class.id == id)
        result = await self._session.execute(stmt)
        entity = result.scalar_one_or_none()
        if entity is None:
            return False
        await self._session.delete(entity)
        await self._session.flush()
        return True
