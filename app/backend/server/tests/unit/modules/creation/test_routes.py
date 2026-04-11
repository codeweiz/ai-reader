"""创作模块路由测试，使用真实数据库和 HTTP 客户端验证所有端点。"""

import uuid
from uuid import UUID

from httpx import AsyncClient
from sqlalchemy.ext.asyncio import AsyncSession

from app.common.auth import create_access_token
from app.modules.creation.entity import CreationEntity
from app.modules.creation.entity_material import CreationMaterialEntity
from tests.helpers import make_uuid


def _auth_headers(user_id: UUID) -> dict[str, str]:
    """生成带 JWT 的认证请求头。"""
    token = create_access_token(user_id)
    return {"Authorization": f"Bearer {token}"}


async def _insert_creation(
    session: AsyncSession,
    *,
    user_id: uuid.UUID,
    title: str = "测试创作",
    status: str = "draft",
    **kwargs: object,
) -> CreationEntity:
    """向数据库插入一条测试创作记录。"""
    entity = CreationEntity(
        id=kwargs.pop("id", make_uuid()),
        user_id=user_id,
        title=title,
        status=status,
        word_count=kwargs.pop("word_count", 0),
        **kwargs,
    )
    session.add(entity)
    await session.flush()
    return entity


async def _insert_material(
    session: AsyncSession,
    *,
    creation_id: uuid.UUID,
    **kwargs: object,
) -> CreationMaterialEntity:
    """向数据库插入一条测试素材记录。"""
    entity = CreationMaterialEntity(
        id=kwargs.pop("id", make_uuid()),
        creation_id=creation_id,
        source_type=kwargs.pop("source_type", "note"),
        source_id=kwargs.pop("source_id", make_uuid()),
        sort_order=kwargs.pop("sort_order", 0),
        **kwargs,
    )
    session.add(entity)
    await session.flush()
    return entity


# -- 创作路由测试 --


class TestCreateCreationRoute:
    """POST /api/creation 端点测试。"""

    async def test_creates_creation(self, client: AsyncClient) -> None:
        """应成功创建创作并返回 200。"""
        user_id = make_uuid()
        response = await client.post(
            "/api/creation",
            json={
                "title": "新创作",
                "content": "初始内容",
                "status": "draft",
                "platform": "公众号",
                "word_count": 100,
            },
            headers=_auth_headers(user_id),
        )

        assert response.status_code == 200
        body = response.json()
        assert body["title"] == "新创作"
        assert body["content"] == "初始内容"
        assert body["status"] == "draft"
        assert body["platform"] == "公众号"
        assert body["word_count"] == 100
        assert body["user_id"] == str(user_id)

    async def test_creates_creation_minimal(self, client: AsyncClient) -> None:
        """仅提供 title 应成功创建。"""
        response = await client.post(
            "/api/creation",
            json={"title": "最小创作"},
            headers=_auth_headers(make_uuid()),
        )

        assert response.status_code == 200
        body = response.json()
        assert body["title"] == "最小创作"
        assert body["status"] == "draft"

    async def test_requires_auth(self, client: AsyncClient) -> None:
        """未认证应返回 422。"""
        response = await client.post(
            "/api/creation",
            json={"title": "无认证"},
        )
        assert response.status_code == 422


class TestListCreationsRoute:
    """GET /api/creation 端点测试。"""

    async def test_returns_user_creations(
        self,
        client: AsyncClient,
        async_session: AsyncSession,
    ) -> None:
        """应返回当前用户的创作列表。"""
        user_id = make_uuid()
        await _insert_creation(async_session, user_id=user_id, title="创作A")
        await _insert_creation(async_session, user_id=user_id, title="创作B")
        await _insert_creation(async_session, user_id=make_uuid(), title="他人")
        await async_session.commit()

        response = await client.get(
            "/api/creation",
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
            await _insert_creation(async_session, user_id=user_id)
        await async_session.commit()

        response = await client.get(
            "/api/creation",
            params={"limit": 2},
            headers=_auth_headers(user_id),
        )

        assert response.status_code == 200
        body = response.json()
        assert len(body["items"]) == 2
        assert body["has_more"] is True


class TestGetCreationRoute:
    """GET /api/creation/{creation_id} 端点测试。"""

    async def test_returns_creation(
        self,
        client: AsyncClient,
        async_session: AsyncSession,
    ) -> None:
        """应返回指定创作。"""
        user_id = make_uuid()
        entity = await _insert_creation(
            async_session,
            user_id=user_id,
            title="详情创作",
        )
        await async_session.commit()

        response = await client.get(
            f"/api/creation/{entity.id}",
            headers=_auth_headers(user_id),
        )

        assert response.status_code == 200
        assert response.json()["title"] == "详情创作"

    async def test_returns_404_for_nonexistent(self, client: AsyncClient) -> None:
        """不存在时应返回 404。"""
        response = await client.get(
            f"/api/creation/{make_uuid()}",
            headers=_auth_headers(make_uuid()),
        )
        assert response.status_code == 404

    async def test_returns_404_for_other_user(
        self,
        client: AsyncClient,
        async_session: AsyncSession,
    ) -> None:
        """查看他人创作应返回 404。"""
        entity = await _insert_creation(async_session, user_id=make_uuid())
        await async_session.commit()

        response = await client.get(
            f"/api/creation/{entity.id}",
            headers=_auth_headers(make_uuid()),
        )
        assert response.status_code == 404


class TestUpdateCreationRoute:
    """PUT /api/creation/{creation_id} 端点测试。"""

    async def test_updates_creation(
        self,
        client: AsyncClient,
        async_session: AsyncSession,
    ) -> None:
        """应成功更新创作。"""
        user_id = make_uuid()
        entity = await _insert_creation(
            async_session,
            user_id=user_id,
            title="原标题",
        )
        await async_session.commit()

        response = await client.put(
            f"/api/creation/{entity.id}",
            json={"title": "新标题", "status": "published"},
            headers=_auth_headers(user_id),
        )

        assert response.status_code == 200
        body = response.json()
        assert body["title"] == "新标题"
        assert body["status"] == "published"

    async def test_returns_404_for_nonexistent(self, client: AsyncClient) -> None:
        """更新不存在的创作应返回 404。"""
        response = await client.put(
            f"/api/creation/{make_uuid()}",
            json={"title": "无效"},
            headers=_auth_headers(make_uuid()),
        )
        assert response.status_code == 404


class TestDeleteCreationRoute:
    """DELETE /api/creation/{creation_id} 端点测试。"""

    async def test_deletes_own_creation(
        self,
        client: AsyncClient,
        async_session: AsyncSession,
    ) -> None:
        """应成功删除自己的创作并返回 204。"""
        user_id = make_uuid()
        entity = await _insert_creation(async_session, user_id=user_id)
        await async_session.commit()

        response = await client.delete(
            f"/api/creation/{entity.id}",
            headers=_auth_headers(user_id),
        )
        assert response.status_code == 204

    async def test_returns_404_for_nonexistent(self, client: AsyncClient) -> None:
        """不存在的创作应返回 404。"""
        response = await client.delete(
            f"/api/creation/{make_uuid()}",
            headers=_auth_headers(make_uuid()),
        )
        assert response.status_code == 404


# -- 素材路由测试 --


class TestAddMaterialRoute:
    """POST /api/creation/{creation_id}/material 端点测试。"""

    async def test_adds_material(
        self,
        client: AsyncClient,
        async_session: AsyncSession,
    ) -> None:
        """应成功添加素材。"""
        user_id = make_uuid()
        creation = await _insert_creation(async_session, user_id=user_id)
        await async_session.commit()

        response = await client.post(
            f"/api/creation/{creation.id}/material",
            json={
                "source_type": "note",
                "source_id": str(make_uuid()),
                "excerpt": "引用内容",
                "sort_order": 1,
            },
            headers=_auth_headers(user_id),
        )

        assert response.status_code == 200
        body = response.json()
        assert body["source_type"] == "note"
        assert body["excerpt"] == "引用内容"
        assert body["sort_order"] == 1
        assert body["creation_id"] == str(creation.id)

    async def test_returns_404_for_nonexistent_creation(
        self,
        client: AsyncClient,
    ) -> None:
        """向不存在的创作添加素材应返回 404。"""
        response = await client.post(
            f"/api/creation/{make_uuid()}/material",
            json={
                "source_type": "note",
                "source_id": str(make_uuid()),
            },
            headers=_auth_headers(make_uuid()),
        )
        assert response.status_code == 404


class TestListMaterialsRoute:
    """GET /api/creation/{creation_id}/material 端点测试。"""

    async def test_returns_materials(
        self,
        client: AsyncClient,
        async_session: AsyncSession,
    ) -> None:
        """应返回创作的素材列表。"""
        user_id = make_uuid()
        creation = await _insert_creation(async_session, user_id=user_id)
        await _insert_material(async_session, creation_id=creation.id)
        await _insert_material(async_session, creation_id=creation.id)
        await async_session.commit()

        response = await client.get(
            f"/api/creation/{creation.id}/material",
            headers=_auth_headers(user_id),
        )

        assert response.status_code == 200
        assert len(response.json()["items"]) == 2

    async def test_returns_404_for_other_user_creation(
        self,
        client: AsyncClient,
        async_session: AsyncSession,
    ) -> None:
        """查询他人创作素材应返回 404。"""
        creation = await _insert_creation(async_session, user_id=make_uuid())
        await async_session.commit()

        response = await client.get(
            f"/api/creation/{creation.id}/material",
            headers=_auth_headers(make_uuid()),
        )
        assert response.status_code == 404


class TestRemoveMaterialRoute:
    """DELETE /api/creation/{creation_id}/material/{material_id} 端点测试。"""

    async def test_removes_material(
        self,
        client: AsyncClient,
        async_session: AsyncSession,
    ) -> None:
        """应成功移除素材并返回 204。"""
        user_id = make_uuid()
        creation = await _insert_creation(async_session, user_id=user_id)
        mat = await _insert_material(async_session, creation_id=creation.id)
        await async_session.commit()

        response = await client.delete(
            f"/api/creation/{creation.id}/material/{mat.id}",
            headers=_auth_headers(user_id),
        )
        assert response.status_code == 204

    async def test_returns_404_for_nonexistent_material(
        self,
        client: AsyncClient,
        async_session: AsyncSession,
    ) -> None:
        """移除不存在的素材应返回 404。"""
        user_id = make_uuid()
        creation = await _insert_creation(async_session, user_id=user_id)
        await async_session.commit()

        response = await client.delete(
            f"/api/creation/{creation.id}/material/{make_uuid()}",
            headers=_auth_headers(user_id),
        )
        assert response.status_code == 404

    async def test_returns_404_for_nonexistent_creation(
        self,
        client: AsyncClient,
    ) -> None:
        """从不存在的创作移除素材应返回 404。"""
        response = await client.delete(
            f"/api/creation/{make_uuid()}/material/{make_uuid()}",
            headers=_auth_headers(make_uuid()),
        )
        assert response.status_code == 404
