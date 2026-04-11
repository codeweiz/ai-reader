"""插件模块仓储层测试，验证 PluginRepository 的 CRUD、软删除、所有权过滤和启用/禁用。"""

import uuid
from datetime import UTC, datetime

import pytest
from sqlalchemy.ext.asyncio import AsyncSession

from app.core.exceptions import AuthorizationError
from app.modules.plugin.entity import PluginEntity
from app.modules.plugin.models import Plugin, PluginCreate, PluginUpdate
from app.modules.plugin.repository import PluginRepository
from tests.helpers import make_uuid

# -- 辅助函数 --


async def _insert_plugin(
    session: AsyncSession,
    *,
    user_id: uuid.UUID | None = None,
    name: str = "测试插件",
    version: str = "1.0.0",
    is_enabled: bool = True,
    **kwargs: object,
) -> PluginEntity:
    """向数据库插入一条测试插件记录。"""
    entity = PluginEntity(
        id=kwargs.pop("id", make_uuid()),
        user_id=user_id or make_uuid(),
        name=name,
        version=version,
        is_enabled=is_enabled,
        installed_at=kwargs.pop("installed_at", datetime.now(UTC)),
        **kwargs,
    )
    session.add(entity)
    await session.flush()
    return entity


# -- PluginRepository 测试 --


class TestPluginRepository:
    """验证 PluginRepository 的 CRUD、软删除、所有权过滤和启用/禁用行为。"""

    async def test_create_plugin_returns_model(
        self,
        async_session: AsyncSession,
    ) -> None:
        """create 应返回 Plugin 领域模型。"""
        repo = PluginRepository(async_session)
        user_id = make_uuid()
        data = PluginCreate(
            name="新插件",
            version="2.0.0",
            description="一个测试插件",
            author="测试作者",
        )
        result = await repo.create(
            data,
            user_id=user_id,
            installed_at=datetime.now(UTC),
        )

        assert isinstance(result, Plugin)
        assert result.name == "新插件"
        assert result.version == "2.0.0"
        assert result.description == "一个测试插件"
        assert result.author == "测试作者"
        assert result.user_id == user_id
        assert result.is_enabled is True

    async def test_get_by_id_for_user_matching(
        self,
        async_session: AsyncSession,
    ) -> None:
        """get_by_id_for_user 应返回匹配用户的插件。"""
        user_id = make_uuid()
        entity = await _insert_plugin(async_session, user_id=user_id)

        repo = PluginRepository(async_session)
        result = await repo.get_by_id_for_user(entity.id, user_id)

        assert result is not None
        assert result.id == entity.id

    async def test_get_by_id_for_user_not_matching(
        self,
        async_session: AsyncSession,
    ) -> None:
        """get_by_id_for_user 对不匹配的用户应返回 None。"""
        entity = await _insert_plugin(async_session, user_id=make_uuid())

        repo = PluginRepository(async_session)
        result = await repo.get_by_id_for_user(entity.id, make_uuid())

        assert result is None

    async def test_list_for_user_returns_own_plugins(
        self,
        async_session: AsyncSession,
    ) -> None:
        """list_for_user 应仅返回当前用户的插件。"""
        user_a = make_uuid()
        user_b = make_uuid()
        await _insert_plugin(async_session, user_id=user_a, name="A的插件")
        await _insert_plugin(async_session, user_id=user_b, name="B的插件")

        repo = PluginRepository(async_session)
        items, _ = await repo.list_for_user(user_a, limit=100)

        assert all(item.user_id == user_a for item in items)
        assert any(item.name == "A的插件" for item in items)

    async def test_list_for_user_pagination(
        self,
        async_session: AsyncSession,
    ) -> None:
        """list_for_user 应支持游标分页。"""
        user_id = make_uuid()
        for i in range(4):
            await _insert_plugin(
                async_session,
                user_id=user_id,
                name=f"分页插件{i}",
            )

        repo = PluginRepository(async_session)
        first_page, has_more = await repo.list_for_user(user_id, limit=2)
        assert len(first_page) == 2
        assert has_more is True

    async def test_update_plugin(
        self,
        async_session: AsyncSession,
    ) -> None:
        """update 应正确更新插件字段。"""
        user_id = make_uuid()
        entity = await _insert_plugin(
            async_session,
            user_id=user_id,
            name="原名称",
        )

        repo = PluginRepository(async_session)
        result = await repo.update(
            entity.id,
            PluginUpdate(name="新名称", version="2.0.0"),
        )

        assert result is not None
        assert result.name == "新名称"
        assert result.version == "2.0.0"

    async def test_update_nonexistent_returns_none(
        self,
        async_session: AsyncSession,
    ) -> None:
        """update 对不存在的插件应返回 None。"""
        repo = PluginRepository(async_session)
        result = await repo.update(make_uuid(), PluginUpdate(name="无效"))
        assert result is None

    async def test_soft_delete_excludes_from_list(
        self,
        async_session: AsyncSession,
    ) -> None:
        """soft_delete 后的插件不应出现在列表中。"""
        user_id = make_uuid()
        e1 = await _insert_plugin(
            async_session,
            user_id=user_id,
            name="保留",
        )
        e2 = await _insert_plugin(
            async_session,
            user_id=user_id,
            name="删除",
        )

        repo = PluginRepository(async_session)
        await repo.soft_delete(e2.id)

        items, _ = await repo.list_for_user(user_id, limit=100)
        ids = [item.id for item in items]
        assert e1.id in ids
        assert e2.id not in ids

    async def test_soft_delete_for_user_owner(
        self,
        async_session: AsyncSession,
    ) -> None:
        """soft_delete_for_user 所有者应能成功删除。"""
        user_id = make_uuid()
        entity = await _insert_plugin(async_session, user_id=user_id)

        repo = PluginRepository(async_session)
        result = await repo.soft_delete_for_user(entity.id, user_id)
        assert result is True

    async def test_soft_delete_for_user_wrong_user_raises(
        self,
        async_session: AsyncSession,
    ) -> None:
        """soft_delete_for_user 非所有者应抛出 AuthorizationError。"""
        entity = await _insert_plugin(async_session, user_id=make_uuid())

        repo = PluginRepository(async_session)
        with pytest.raises(AuthorizationError):
            await repo.soft_delete_for_user(entity.id, make_uuid())

    async def test_soft_delete_for_user_nonexistent_returns_false(
        self,
        async_session: AsyncSession,
    ) -> None:
        """soft_delete_for_user 对不存在的插件应返回 False。"""
        repo = PluginRepository(async_session)
        result = await repo.soft_delete_for_user(make_uuid(), make_uuid())
        assert result is False

    async def test_toggle_enables_plugin(
        self,
        async_session: AsyncSession,
    ) -> None:
        """toggle 应能启用插件。"""
        user_id = make_uuid()
        entity = await _insert_plugin(
            async_session,
            user_id=user_id,
            is_enabled=False,
        )

        repo = PluginRepository(async_session)
        result = await repo.toggle(entity.id, True)

        assert result is not None
        assert result.is_enabled is True

    async def test_toggle_disables_plugin(
        self,
        async_session: AsyncSession,
    ) -> None:
        """toggle 应能禁用插件。"""
        user_id = make_uuid()
        entity = await _insert_plugin(
            async_session,
            user_id=user_id,
            is_enabled=True,
        )

        repo = PluginRepository(async_session)
        result = await repo.toggle(entity.id, False)

        assert result is not None
        assert result.is_enabled is False

    async def test_toggle_nonexistent_returns_none(
        self,
        async_session: AsyncSession,
    ) -> None:
        """toggle 对不存在的插件应返回 None。"""
        repo = PluginRepository(async_session)
        result = await repo.toggle(make_uuid(), True)
        assert result is None

    async def test_list_enabled_returns_only_enabled(
        self,
        async_session: AsyncSession,
    ) -> None:
        """list_enabled 应仅返回已启用的插件。"""
        user_id = make_uuid()
        await _insert_plugin(
            async_session,
            user_id=user_id,
            name="已启用",
            is_enabled=True,
        )
        await _insert_plugin(
            async_session,
            user_id=user_id,
            name="已禁用",
            is_enabled=False,
        )

        repo = PluginRepository(async_session)
        items = await repo.list_enabled(user_id)

        assert all(item.is_enabled is True for item in items)
        assert any(item.name == "已启用" for item in items)
        assert not any(item.name == "已禁用" for item in items)

    async def test_list_enabled_excludes_other_users(
        self,
        async_session: AsyncSession,
    ) -> None:
        """list_enabled 应排除其他用户的插件。"""
        user_a = make_uuid()
        user_b = make_uuid()
        await _insert_plugin(async_session, user_id=user_a, name="A的插件")
        await _insert_plugin(async_session, user_id=user_b, name="B的插件")

        repo = PluginRepository(async_session)
        items = await repo.list_enabled(user_a)

        assert all(item.user_id == user_a for item in items)

    async def test_list_enabled_excludes_soft_deleted(
        self,
        async_session: AsyncSession,
    ) -> None:
        """list_enabled 应排除已软删除的插件。"""
        user_id = make_uuid()
        entity = await _insert_plugin(
            async_session,
            user_id=user_id,
            name="将被删除",
        )

        repo = PluginRepository(async_session)
        await repo.soft_delete(entity.id)

        items = await repo.list_enabled(user_id)
        assert not any(item.name == "将被删除" for item in items)
