"""创作模块仓储层，提供创作和素材的数据持久化操作。"""

import logging
from uuid import UUID

from sqlalchemy import select

from app.common.repository import (
    BaseRepository,
    OwnedRepositoryMixin,
    SoftDeleteRepository,
)
from app.modules.creation.entity import CreationEntity
from app.modules.creation.entity_material import CreationMaterialEntity
from app.modules.creation.models import (
    Creation,
    CreationCreate,
    CreationMaterial,
    CreationMaterialCreate,
    CreationUpdate,
)

logger = logging.getLogger(__name__)


# CreationMaterial 不需要 Update 类型
class _MaterialUpdatePlaceholder:
    """占位更新类型（素材不支持更新）。"""

    pass


class CreationRepository(
    SoftDeleteRepository[CreationEntity, Creation, CreationCreate, CreationUpdate],
    OwnedRepositoryMixin[CreationEntity, Creation],
):
    """创作仓储，支持软删除和所有权过滤。"""

    entity_class = CreationEntity
    model_class = Creation


class CreationMaterialRepository(
    BaseRepository[CreationMaterialEntity, CreationMaterial, CreationMaterialCreate],
):
    """创作素材仓储，仅支持创建和查询。"""

    entity_class = CreationMaterialEntity
    model_class = CreationMaterial

    async def list_by_creation(
        self,
        creation_id: UUID,
        *,
        before: UUID | None = None,
        limit: int = 50,
    ) -> tuple[list[CreationMaterial], bool]:
        """按创作查询素材列表（游标分页）。

        Args:
            creation_id: 创作 UUID
            before: 游标 ID
            limit: 每页数量

        Returns:
            (素材列表, 是否还有更多)
        """
        stmt = self._base_query().where(
            self.entity_class.creation_id == creation_id,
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
        """硬删除素材。

        Args:
            id: 素材 UUID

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
