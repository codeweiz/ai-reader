"""插件模块仓储层，提供插件的数据持久化操作。"""

import logging
from uuid import UUID

from app.common.repository import OwnedRepositoryMixin, SoftDeleteRepository
from app.modules.plugin.entity import PluginEntity
from app.modules.plugin.models import Plugin, PluginCreate, PluginUpdate

logger = logging.getLogger(__name__)


class PluginRepository(
    SoftDeleteRepository[PluginEntity, Plugin, PluginCreate, PluginUpdate],
    OwnedRepositoryMixin[PluginEntity, Plugin],
):
    """插件仓储，支持软删除和所有权过滤。"""

    entity_class = PluginEntity
    model_class = Plugin

    async def list_enabled(
        self,
        user_id: UUID,
    ) -> list[Plugin]:
        """查询用户的已启用插件列表。

        Args:
            user_id: 用户 UUID

        Returns:
            已启用的插件列表
        """
        stmt = (
            self._owned_query(user_id)
            .where(self.entity_class.is_enabled.is_(True))
            .order_by(self.entity_class.created_at.desc())
        )
        result = await self._session.execute(stmt)
        entities = list(result.scalars().all())
        return self._to_models(entities)

    async def toggle(self, id: UUID, is_enabled: bool) -> Plugin | None:
        """切换插件启用/禁用状态。

        Args:
            id: 插件 UUID
            is_enabled: 是否启用

        Returns:
            更新后的插件，不存在时返回 None
        """
        stmt = self._base_query().where(self.entity_class.id == id)
        result = await self._session.execute(stmt)
        entity = result.scalar_one_or_none()
        if entity is None:
            return None
        entity.is_enabled = is_enabled
        await self._session.flush()
        await self._session.refresh(entity)
        return self._to_model(entity)
