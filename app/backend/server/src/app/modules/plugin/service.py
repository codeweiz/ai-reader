"""插件模块服务层，编排插件注册、启用/禁用等业务逻辑。"""

import logging
from datetime import UTC, datetime
from uuid import UUID

from app.common.service import ServiceMixin
from app.modules.plugin.models import Plugin, PluginCreate, PluginUpdate
from app.modules.plugin.repository import PluginRepository

logger = logging.getLogger(__name__)


class PluginService(ServiceMixin):
    """插件服务，提供插件注册、CRUD 和启用/禁用管理能力。"""

    def __init__(self, plugin_repo: PluginRepository) -> None:
        self._plugin_repo = plugin_repo

    async def register_plugin(
        self,
        user_id: UUID,
        data: PluginCreate,
    ) -> Plugin:
        """注册新插件。

        Args:
            user_id: 当前用户 UUID
            data: 插件创建数据

        Returns:
            注册成功的插件
        """
        plugin = await self._plugin_repo.create(
            data,
            user_id=user_id,
            installed_at=datetime.now(UTC),
        )
        logger.info("插件注册成功: user=%s, plugin=%s", user_id, plugin.id)
        return plugin

    async def list_plugins(
        self,
        user_id: UUID,
        *,
        before: UUID | None = None,
        limit: int = 20,
    ) -> tuple[list[Plugin], bool]:
        """查询用户的插件列表（游标分页）。

        Args:
            user_id: 当前用户 UUID
            before: 游标 ID
            limit: 每页数量

        Returns:
            (插件列表, 是否还有更多)
        """
        return await self._plugin_repo.list_for_user(
            user_id,
            before=before,
            limit=limit,
        )

    async def get_plugin(
        self,
        user_id: UUID,
        plugin_id: UUID,
    ) -> Plugin:
        """获取插件详情。

        Args:
            user_id: 当前用户 UUID
            plugin_id: 插件 UUID

        Returns:
            插件详情

        Raises:
            NotFoundError: 插件不存在或不属于当前用户
        """
        plugin = self._get_or_raise(
            await self._plugin_repo.get_by_id_for_user(plugin_id, user_id),
            message="插件不存在",
        )
        return plugin

    async def update_plugin(
        self,
        user_id: UUID,
        plugin_id: UUID,
        data: PluginUpdate,
    ) -> Plugin:
        """更新插件信息。

        Args:
            user_id: 当前用户 UUID
            plugin_id: 插件 UUID
            data: 更新数据

        Returns:
            更新后的插件

        Raises:
            NotFoundError: 插件不存在或不属于当前用户
        """
        self._get_or_raise(
            await self._plugin_repo.get_by_id_for_user(plugin_id, user_id),
            message="插件不存在",
        )
        updated = self._get_or_raise(
            await self._plugin_repo.update(plugin_id, data),
            message="插件不存在",
        )
        logger.info("插件更新成功: user=%s, plugin=%s", user_id, plugin_id)
        return updated

    async def toggle_plugin(
        self,
        user_id: UUID,
        plugin_id: UUID,
        is_enabled: bool,
    ) -> Plugin:
        """切换插件启用/禁用状态。

        Args:
            user_id: 当前用户 UUID
            plugin_id: 插件 UUID
            is_enabled: 是否启用

        Returns:
            更新后的插件

        Raises:
            NotFoundError: 插件不存在或不属于当前用户
        """
        self._get_or_raise(
            await self._plugin_repo.get_by_id_for_user(plugin_id, user_id),
            message="插件不存在",
        )
        toggled = self._get_or_raise(
            await self._plugin_repo.toggle(plugin_id, is_enabled),
            message="插件不存在",
        )
        status = "启用" if is_enabled else "禁用"
        logger.info("插件%s成功: user=%s, plugin=%s", status, user_id, plugin_id)
        return toggled

    async def delete_plugin(
        self,
        user_id: UUID,
        plugin_id: UUID,
    ) -> None:
        """删除插件（软删除）。

        Args:
            user_id: 当前用户 UUID
            plugin_id: 插件 UUID

        Raises:
            NotFoundError: 插件不存在
            AuthorizationError: 插件不属于当前用户
        """
        deleted = await self._plugin_repo.soft_delete_for_user(
            plugin_id,
            user_id,
        )
        if not deleted:
            from app.core.exceptions import NotFoundError

            raise NotFoundError("插件不存在")
        logger.info("插件删除成功: user=%s, plugin=%s", user_id, plugin_id)
