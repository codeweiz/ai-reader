"""插件模块服务层测试，使用真实数据库验证 PluginService 的业务逻辑。"""

import uuid
from datetime import UTC, datetime

import pytest
from sqlalchemy.ext.asyncio import AsyncSession

from app.core.exceptions import NotFoundError
from app.modules.plugin.entity import PluginEntity
from app.modules.plugin.models import PluginCreate, PluginUpdate
from app.modules.plugin.repository import PluginRepository
from app.modules.plugin.service import PluginService
from tests.helpers import make_uuid

# -- 辅助函数 --


def _make_service(session: AsyncSession) -> PluginService:
    """创建 PluginService 实例。"""
    plugin_repo = PluginRepository(session)
    return PluginService(plugin_repo)


async def _insert_plugin(
    session: AsyncSession,
    *,
    user_id: uuid.UUID,
    name: str = "测试插件",
    version: str = "1.0.0",
    is_enabled: bool = True,
) -> PluginEntity:
    """直接向数据库插入插件实体。"""
    entity = PluginEntity(
        id=make_uuid(),
        user_id=user_id,
        name=name,
        version=version,
        is_enabled=is_enabled,
        installed_at=datetime.now(UTC),
    )
    session.add(entity)
    await session.flush()
    return entity


# -- 插件服务测试 --


class TestPluginServiceCRUD:
    """验证 PluginService 的 CRUD 业务逻辑。"""

    async def test_register_plugin(self, async_session: AsyncSession) -> None:
        """register_plugin 应创建并返回插件。"""
        service = _make_service(async_session)
        user_id = make_uuid()
        data = PluginCreate(
            name="新插件",
            version="1.0.0",
            description="描述",
            author="作者",
        )

        result = await service.register_plugin(user_id, data)

        assert result.name == "新插件"
        assert result.version == "1.0.0"
        assert result.description == "描述"
        assert result.user_id == user_id
        assert result.is_enabled is True
        assert result.installed_at is not None

    async def test_get_plugin_existing(self, async_session: AsyncSession) -> None:
        """get_plugin 应返回存在的插件。"""
        user_id = make_uuid()
        entity = await _insert_plugin(async_session, user_id=user_id)
        service = _make_service(async_session)

        result = await service.get_plugin(user_id, entity.id)

        assert result.id == entity.id
        assert result.name == "测试插件"

    async def test_get_plugin_not_found_raises(
        self,
        async_session: AsyncSession,
    ) -> None:
        """get_plugin 查询不存在的插件应抛出 NotFoundError。"""
        service = _make_service(async_session)
        with pytest.raises(NotFoundError):
            await service.get_plugin(make_uuid(), make_uuid())

    async def test_get_plugin_wrong_user_raises(
        self,
        async_session: AsyncSession,
    ) -> None:
        """get_plugin 查询他人的插件应抛出 NotFoundError。"""
        entity = await _insert_plugin(async_session, user_id=make_uuid())
        service = _make_service(async_session)

        with pytest.raises(NotFoundError):
            await service.get_plugin(make_uuid(), entity.id)

    async def test_list_plugins(self, async_session: AsyncSession) -> None:
        """list_plugins 应返回用户的插件列表。"""
        user_id = make_uuid()
        await _insert_plugin(async_session, user_id=user_id, name="插件1")
        await _insert_plugin(async_session, user_id=user_id, name="插件2")
        await _insert_plugin(async_session, user_id=make_uuid(), name="他人")

        service = _make_service(async_session)
        items, _ = await service.list_plugins(user_id, limit=100)

        assert len(items) == 2
        assert all(item.user_id == user_id for item in items)

    async def test_update_plugin(self, async_session: AsyncSession) -> None:
        """update_plugin 应更新插件信息。"""
        user_id = make_uuid()
        entity = await _insert_plugin(
            async_session,
            user_id=user_id,
            name="原名称",
        )

        service = _make_service(async_session)
        result = await service.update_plugin(
            user_id,
            entity.id,
            PluginUpdate(name="新名称"),
        )

        assert result.name == "新名称"

    async def test_update_plugin_not_found_raises(
        self,
        async_session: AsyncSession,
    ) -> None:
        """update_plugin 更新不存在的插件应抛出 NotFoundError。"""
        service = _make_service(async_session)
        with pytest.raises(NotFoundError):
            await service.update_plugin(
                make_uuid(),
                make_uuid(),
                PluginUpdate(name="无效"),
            )

    async def test_update_plugin_wrong_user_raises(
        self,
        async_session: AsyncSession,
    ) -> None:
        """update_plugin 更新他人的插件应抛出 NotFoundError。"""
        entity = await _insert_plugin(async_session, user_id=make_uuid())
        service = _make_service(async_session)

        with pytest.raises(NotFoundError):
            await service.update_plugin(
                make_uuid(),
                entity.id,
                PluginUpdate(name="无权"),
            )

    async def test_delete_plugin(self, async_session: AsyncSession) -> None:
        """delete_plugin 应软删除插件。"""
        user_id = make_uuid()
        entity = await _insert_plugin(async_session, user_id=user_id)

        service = _make_service(async_session)
        await service.delete_plugin(user_id, entity.id)

        with pytest.raises(NotFoundError):
            await service.get_plugin(user_id, entity.id)

    async def test_delete_plugin_not_found_raises(
        self,
        async_session: AsyncSession,
    ) -> None:
        """delete_plugin 删除不存在的插件应抛出 NotFoundError。"""
        service = _make_service(async_session)
        with pytest.raises(NotFoundError):
            await service.delete_plugin(make_uuid(), make_uuid())


class TestPluginServiceToggle:
    """验证 PluginService 的启用/禁用业务逻辑。"""

    async def test_toggle_enable(self, async_session: AsyncSession) -> None:
        """toggle_plugin 应能启用插件。"""
        user_id = make_uuid()
        entity = await _insert_plugin(
            async_session,
            user_id=user_id,
            is_enabled=False,
        )

        service = _make_service(async_session)
        result = await service.toggle_plugin(user_id, entity.id, True)

        assert result.is_enabled is True

    async def test_toggle_disable(self, async_session: AsyncSession) -> None:
        """toggle_plugin 应能禁用插件。"""
        user_id = make_uuid()
        entity = await _insert_plugin(
            async_session,
            user_id=user_id,
            is_enabled=True,
        )

        service = _make_service(async_session)
        result = await service.toggle_plugin(user_id, entity.id, False)

        assert result.is_enabled is False

    async def test_toggle_not_found_raises(
        self,
        async_session: AsyncSession,
    ) -> None:
        """toggle_plugin 对不存在的插件应抛出 NotFoundError。"""
        service = _make_service(async_session)
        with pytest.raises(NotFoundError):
            await service.toggle_plugin(make_uuid(), make_uuid(), True)

    async def test_toggle_wrong_user_raises(
        self,
        async_session: AsyncSession,
    ) -> None:
        """toggle_plugin 操作他人的插件应抛出 NotFoundError。"""
        entity = await _insert_plugin(async_session, user_id=make_uuid())
        service = _make_service(async_session)

        with pytest.raises(NotFoundError):
            await service.toggle_plugin(make_uuid(), entity.id, False)
