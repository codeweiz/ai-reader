"""插件模块路由测试，使用真实数据库和 HTTP 客户端验证所有端点。"""

import uuid
from datetime import UTC, datetime
from uuid import UUID

from httpx import AsyncClient
from sqlalchemy.ext.asyncio import AsyncSession

from app.common.auth import create_access_token
from app.modules.plugin.entity import PluginEntity
from tests.helpers import make_uuid


def _auth_headers(user_id: UUID) -> dict[str, str]:
    """生成带 JWT 的认证请求头。"""
    token = create_access_token(user_id)
    return {"Authorization": f"Bearer {token}"}


async def _insert_plugin(
    session: AsyncSession,
    *,
    user_id: uuid.UUID,
    name: str = "测试插件",
    version: str = "1.0.0",
    is_enabled: bool = True,
    **kwargs: object,
) -> PluginEntity:
    """向数据库插入一条测试插件记录。"""
    entity = PluginEntity(
        id=kwargs.pop("id", make_uuid()),
        user_id=user_id,
        name=name,
        version=version,
        is_enabled=is_enabled,
        installed_at=kwargs.pop("installed_at", datetime.now(UTC)),
        **kwargs,
    )
    session.add(entity)
    await session.flush()
    return entity


# -- 插件路由测试 --


class TestRegisterPluginRoute:
    """POST /api/plugin 端点测试。"""

    async def test_registers_plugin(self, client: AsyncClient) -> None:
        """应成功注册插件并返回 200。"""
        user_id = make_uuid()
        response = await client.post(
            "/api/plugin",
            json={
                "name": "新插件",
                "version": "1.0.0",
                "description": "描述",
                "author": "作者",
                "source_url": "https://example.com/plugin",
            },
            headers=_auth_headers(user_id),
        )

        assert response.status_code == 200
        body = response.json()
        assert body["name"] == "新插件"
        assert body["version"] == "1.0.0"
        assert body["description"] == "描述"
        assert body["author"] == "作者"
        assert body["user_id"] == str(user_id)
        assert body["is_enabled"] is True

    async def test_registers_plugin_minimal(self, client: AsyncClient) -> None:
        """仅提供必需字段应成功注册。"""
        response = await client.post(
            "/api/plugin",
            json={"name": "最小插件", "version": "0.1.0"},
            headers=_auth_headers(make_uuid()),
        )

        assert response.status_code == 200
        body = response.json()
        assert body["name"] == "最小插件"
        assert body["version"] == "0.1.0"

    async def test_requires_auth(self, client: AsyncClient) -> None:
        """未认证应返回 422。"""
        response = await client.post(
            "/api/plugin",
            json={"name": "无认证", "version": "1.0.0"},
        )
        assert response.status_code == 422


class TestListPluginsRoute:
    """GET /api/plugin 端点测试。"""

    async def test_returns_user_plugins(
        self,
        client: AsyncClient,
        async_session: AsyncSession,
    ) -> None:
        """应返回当前用户的插件列表。"""
        user_id = make_uuid()
        await _insert_plugin(async_session, user_id=user_id, name="插件A")
        await _insert_plugin(async_session, user_id=user_id, name="插件B")
        await _insert_plugin(async_session, user_id=make_uuid(), name="他人")
        await async_session.commit()

        response = await client.get(
            "/api/plugin",
            headers=_auth_headers(user_id),
        )

        assert response.status_code == 200
        body = response.json()
        assert len(body["items"]) == 2

    async def test_pagination(
        self,
        client: AsyncClient,
        async_session: AsyncSession,
    ) -> None:
        """应支持 limit 分页。"""
        user_id = make_uuid()
        for _ in range(3):
            await _insert_plugin(async_session, user_id=user_id)
        await async_session.commit()

        response = await client.get(
            "/api/plugin",
            params={"limit": 2},
            headers=_auth_headers(user_id),
        )

        assert response.status_code == 200
        body = response.json()
        assert len(body["items"]) == 2
        assert body["has_more"] is True


class TestGetPluginRoute:
    """GET /api/plugin/{plugin_id} 端点测试。"""

    async def test_returns_plugin(
        self,
        client: AsyncClient,
        async_session: AsyncSession,
    ) -> None:
        """应返回指定插件。"""
        user_id = make_uuid()
        entity = await _insert_plugin(
            async_session,
            user_id=user_id,
            name="详情插件",
        )
        await async_session.commit()

        response = await client.get(
            f"/api/plugin/{entity.id}",
            headers=_auth_headers(user_id),
        )

        assert response.status_code == 200
        assert response.json()["name"] == "详情插件"

    async def test_returns_404_for_nonexistent(self, client: AsyncClient) -> None:
        """不存在时应返回 404。"""
        response = await client.get(
            f"/api/plugin/{make_uuid()}",
            headers=_auth_headers(make_uuid()),
        )
        assert response.status_code == 404

    async def test_returns_404_for_other_user(
        self,
        client: AsyncClient,
        async_session: AsyncSession,
    ) -> None:
        """查看他人插件应返回 404。"""
        entity = await _insert_plugin(async_session, user_id=make_uuid())
        await async_session.commit()

        response = await client.get(
            f"/api/plugin/{entity.id}",
            headers=_auth_headers(make_uuid()),
        )
        assert response.status_code == 404


class TestUpdatePluginRoute:
    """PUT /api/plugin/{plugin_id} 端点测试。"""

    async def test_updates_plugin(
        self,
        client: AsyncClient,
        async_session: AsyncSession,
    ) -> None:
        """应成功更新插件信息。"""
        user_id = make_uuid()
        entity = await _insert_plugin(
            async_session,
            user_id=user_id,
            name="原名称",
        )
        await async_session.commit()

        response = await client.put(
            f"/api/plugin/{entity.id}",
            json={"name": "新名称", "version": "2.0.0"},
            headers=_auth_headers(user_id),
        )

        assert response.status_code == 200
        body = response.json()
        assert body["name"] == "新名称"
        assert body["version"] == "2.0.0"

    async def test_returns_404_for_nonexistent(self, client: AsyncClient) -> None:
        """更新不存在的插件应返回 404。"""
        response = await client.put(
            f"/api/plugin/{make_uuid()}",
            json={"name": "无效"},
            headers=_auth_headers(make_uuid()),
        )
        assert response.status_code == 404

    async def test_returns_404_for_other_user(
        self,
        client: AsyncClient,
        async_session: AsyncSession,
    ) -> None:
        """更新他人插件应返回 404。"""
        entity = await _insert_plugin(async_session, user_id=make_uuid())
        await async_session.commit()

        response = await client.put(
            f"/api/plugin/{entity.id}",
            json={"name": "无权"},
            headers=_auth_headers(make_uuid()),
        )
        assert response.status_code == 404


class TestTogglePluginRoute:
    """PUT /api/plugin/{plugin_id}/toggle 端点测试。"""

    async def test_enables_plugin(
        self,
        client: AsyncClient,
        async_session: AsyncSession,
    ) -> None:
        """应成功启用插件。"""
        user_id = make_uuid()
        entity = await _insert_plugin(
            async_session,
            user_id=user_id,
            is_enabled=False,
        )
        await async_session.commit()

        response = await client.put(
            f"/api/plugin/{entity.id}/toggle",
            json={"is_enabled": True},
            headers=_auth_headers(user_id),
        )

        assert response.status_code == 200
        assert response.json()["is_enabled"] is True

    async def test_disables_plugin(
        self,
        client: AsyncClient,
        async_session: AsyncSession,
    ) -> None:
        """应成功禁用插件。"""
        user_id = make_uuid()
        entity = await _insert_plugin(
            async_session,
            user_id=user_id,
            is_enabled=True,
        )
        await async_session.commit()

        response = await client.put(
            f"/api/plugin/{entity.id}/toggle",
            json={"is_enabled": False},
            headers=_auth_headers(user_id),
        )

        assert response.status_code == 200
        assert response.json()["is_enabled"] is False

    async def test_returns_404_for_nonexistent(self, client: AsyncClient) -> None:
        """对不存在的插件应返回 404。"""
        response = await client.put(
            f"/api/plugin/{make_uuid()}/toggle",
            json={"is_enabled": True},
            headers=_auth_headers(make_uuid()),
        )
        assert response.status_code == 404


class TestDeletePluginRoute:
    """DELETE /api/plugin/{plugin_id} 端点测试。"""

    async def test_deletes_own_plugin(
        self,
        client: AsyncClient,
        async_session: AsyncSession,
    ) -> None:
        """应成功删除自己的插件并返回 204。"""
        user_id = make_uuid()
        entity = await _insert_plugin(async_session, user_id=user_id)
        await async_session.commit()

        response = await client.delete(
            f"/api/plugin/{entity.id}",
            headers=_auth_headers(user_id),
        )
        assert response.status_code == 204

    async def test_returns_404_for_nonexistent(self, client: AsyncClient) -> None:
        """不存在的插件应返回 404。"""
        response = await client.delete(
            f"/api/plugin/{make_uuid()}",
            headers=_auth_headers(make_uuid()),
        )
        assert response.status_code == 404
