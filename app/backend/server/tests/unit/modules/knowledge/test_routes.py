"""知识模块路由测试，使用真实数据库和 HTTP 客户端验证所有端点。"""

import uuid
from uuid import UUID

from httpx import AsyncClient
from sqlalchemy.ext.asyncio import AsyncSession

from app.common.auth import create_access_token
from app.modules.knowledge.entity import KnowledgeLinkEntity
from app.modules.knowledge.entity_theme_card import ThemeCardEntity
from app.modules.knowledge.entity_theme_card_item import ThemeCardItemEntity
from tests.helpers import make_uuid


def _auth_headers(user_id: UUID) -> dict[str, str]:
    """生成带 JWT 的认证请求头。"""
    token = create_access_token(user_id)
    return {"Authorization": f"Bearer {token}"}


async def _insert_link(
    session: AsyncSession,
    *,
    user_id: uuid.UUID,
    **kwargs: object,
) -> KnowledgeLinkEntity:
    """向数据库插入一条测试知识关联记录。"""
    entity = KnowledgeLinkEntity(
        id=kwargs.pop("id", make_uuid()),
        user_id=user_id,
        source_type=kwargs.pop("source_type", "note"),
        source_id=kwargs.pop("source_id", make_uuid()),
        target_type=kwargs.pop("target_type", "note"),
        target_id=kwargs.pop("target_id", make_uuid()),
        relationship_type=kwargs.pop("relationship_type", "similar"),
        **kwargs,
    )
    session.add(entity)
    await session.flush()
    return entity


async def _insert_card(
    session: AsyncSession,
    *,
    user_id: uuid.UUID,
    title: str = "测试卡片",
    **kwargs: object,
) -> ThemeCardEntity:
    """向数据库插入一条测试主题卡片记录。"""
    entity = ThemeCardEntity(
        id=kwargs.pop("id", make_uuid()),
        user_id=user_id,
        title=title,
        item_count=kwargs.pop("item_count", 0),
        **kwargs,
    )
    session.add(entity)
    await session.flush()
    return entity


async def _insert_card_item(
    session: AsyncSession,
    *,
    theme_card_id: uuid.UUID,
    **kwargs: object,
) -> ThemeCardItemEntity:
    """向数据库插入一条测试卡片条目记录。"""
    entity = ThemeCardItemEntity(
        id=kwargs.pop("id", make_uuid()),
        theme_card_id=theme_card_id,
        source_type=kwargs.pop("source_type", "note"),
        source_id=kwargs.pop("source_id", make_uuid()),
        sort_order=kwargs.pop("sort_order", 0),
        **kwargs,
    )
    session.add(entity)
    await session.flush()
    return entity


# -- 知识关联路由测试 --


class TestCreateLinkRoute:
    """POST /api/knowledge/link 端点测试。"""

    async def test_creates_link(self, client: AsyncClient) -> None:
        """应成功创建知识关联并返回 200。"""
        user_id = make_uuid()
        response = await client.post(
            "/api/knowledge/link",
            json={
                "source_type": "note",
                "source_id": str(make_uuid()),
                "target_type": "book",
                "target_id": str(make_uuid()),
                "relationship_type": "references",
                "similarity_score": 0.9,
            },
            headers=_auth_headers(user_id),
        )

        assert response.status_code == 200
        body = response.json()
        assert body["source_type"] == "note"
        assert body["relationship_type"] == "references"
        assert body["similarity_score"] == 0.9
        assert body["user_id"] == str(user_id)

    async def test_requires_auth(self, client: AsyncClient) -> None:
        """未认证应返回 422。"""
        response = await client.post(
            "/api/knowledge/link",
            json={
                "source_type": "note",
                "source_id": str(make_uuid()),
                "target_type": "note",
                "target_id": str(make_uuid()),
                "relationship_type": "similar",
            },
        )
        assert response.status_code == 422


class TestListLinksRoute:
    """GET /api/knowledge/link 端点测试。"""

    async def test_returns_user_links(
        self,
        client: AsyncClient,
        async_session: AsyncSession,
    ) -> None:
        """应返回当前用户的关联列表。"""
        user_id = make_uuid()
        await _insert_link(async_session, user_id=user_id)
        await _insert_link(async_session, user_id=user_id)
        await _insert_link(async_session, user_id=make_uuid())
        await async_session.commit()

        response = await client.get(
            "/api/knowledge/link",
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
            await _insert_link(async_session, user_id=user_id)
        await async_session.commit()

        response = await client.get(
            "/api/knowledge/link",
            params={"limit": 2},
            headers=_auth_headers(user_id),
        )

        assert response.status_code == 200
        body = response.json()
        assert len(body["items"]) == 2
        assert body["has_more"] is True


class TestDeleteLinkRoute:
    """DELETE /api/knowledge/link/{link_id} 端点测试。"""

    async def test_deletes_own_link(
        self,
        client: AsyncClient,
        async_session: AsyncSession,
    ) -> None:
        """应成功删除自己的关联并返回 204。"""
        user_id = make_uuid()
        entity = await _insert_link(async_session, user_id=user_id)
        await async_session.commit()

        response = await client.delete(
            f"/api/knowledge/link/{entity.id}",
            headers=_auth_headers(user_id),
        )
        assert response.status_code == 204

    async def test_returns_404_for_nonexistent(self, client: AsyncClient) -> None:
        """不存在的关联应返回 404。"""
        response = await client.delete(
            f"/api/knowledge/link/{make_uuid()}",
            headers=_auth_headers(make_uuid()),
        )
        assert response.status_code == 404

    async def test_returns_403_for_other_user(
        self,
        client: AsyncClient,
        async_session: AsyncSession,
    ) -> None:
        """删除他人关联应返回 403。"""
        entity = await _insert_link(async_session, user_id=make_uuid())
        await async_session.commit()

        response = await client.delete(
            f"/api/knowledge/link/{entity.id}",
            headers=_auth_headers(make_uuid()),
        )
        assert response.status_code == 403


# -- 主题卡片路由测试 --


class TestCreateCardRoute:
    """POST /api/knowledge/card 端点测试。"""

    async def test_creates_card(self, client: AsyncClient) -> None:
        """应成功创建主题卡片并返回 200。"""
        user_id = make_uuid()
        response = await client.post(
            "/api/knowledge/card",
            json={
                "title": "新卡片",
                "description": "描述",
                "topic": "技术",
            },
            headers=_auth_headers(user_id),
        )

        assert response.status_code == 200
        body = response.json()
        assert body["title"] == "新卡片"
        assert body["description"] == "描述"
        assert body["user_id"] == str(user_id)

    async def test_creates_card_minimal(self, client: AsyncClient) -> None:
        """仅提供 title 应成功创建。"""
        response = await client.post(
            "/api/knowledge/card",
            json={"title": "最小卡片"},
            headers=_auth_headers(make_uuid()),
        )

        assert response.status_code == 200
        assert response.json()["title"] == "最小卡片"


class TestListCardsRoute:
    """GET /api/knowledge/card 端点测试。"""

    async def test_returns_user_cards(
        self,
        client: AsyncClient,
        async_session: AsyncSession,
    ) -> None:
        """应返回当前用户的卡片列表。"""
        user_id = make_uuid()
        await _insert_card(async_session, user_id=user_id, title="卡片A")
        await _insert_card(async_session, user_id=user_id, title="卡片B")
        await async_session.commit()

        response = await client.get(
            "/api/knowledge/card",
            headers=_auth_headers(user_id),
        )

        assert response.status_code == 200
        assert len(response.json()["items"]) == 2


class TestGetCardRoute:
    """GET /api/knowledge/card/{card_id} 端点测试。"""

    async def test_returns_card(
        self,
        client: AsyncClient,
        async_session: AsyncSession,
    ) -> None:
        """应返回指定卡片。"""
        user_id = make_uuid()
        entity = await _insert_card(async_session, user_id=user_id, title="详情卡片")
        await async_session.commit()

        response = await client.get(
            f"/api/knowledge/card/{entity.id}",
            headers=_auth_headers(user_id),
        )

        assert response.status_code == 200
        assert response.json()["title"] == "详情卡片"

    async def test_returns_404_for_nonexistent(self, client: AsyncClient) -> None:
        """不存在时应返回 404。"""
        response = await client.get(
            f"/api/knowledge/card/{make_uuid()}",
            headers=_auth_headers(make_uuid()),
        )
        assert response.status_code == 404


class TestUpdateCardRoute:
    """PUT /api/knowledge/card/{card_id} 端点测试。"""

    async def test_updates_card(
        self,
        client: AsyncClient,
        async_session: AsyncSession,
    ) -> None:
        """应成功更新卡片。"""
        user_id = make_uuid()
        entity = await _insert_card(
            async_session,
            user_id=user_id,
            title="原标题",
        )
        await async_session.commit()

        response = await client.put(
            f"/api/knowledge/card/{entity.id}",
            json={"title": "新标题"},
            headers=_auth_headers(user_id),
        )

        assert response.status_code == 200
        assert response.json()["title"] == "新标题"

    async def test_returns_404_for_nonexistent(self, client: AsyncClient) -> None:
        """更新不存在的卡片应返回 404。"""
        response = await client.put(
            f"/api/knowledge/card/{make_uuid()}",
            json={"title": "无效"},
            headers=_auth_headers(make_uuid()),
        )
        assert response.status_code == 404


# -- 卡片条目路由测试 --


class TestAddCardItemRoute:
    """POST /api/knowledge/card/{card_id}/item 端点测试。"""

    async def test_adds_item(
        self,
        client: AsyncClient,
        async_session: AsyncSession,
    ) -> None:
        """应成功添加条目。"""
        user_id = make_uuid()
        card = await _insert_card(async_session, user_id=user_id)
        await async_session.commit()

        response = await client.post(
            f"/api/knowledge/card/{card.id}/item",
            json={
                "source_type": "note",
                "source_id": str(make_uuid()),
                "sort_order": 1,
            },
            headers=_auth_headers(user_id),
        )

        assert response.status_code == 200
        body = response.json()
        assert body["source_type"] == "note"
        assert body["sort_order"] == 1
        assert body["theme_card_id"] == str(card.id)

    async def test_returns_404_for_nonexistent_card(
        self,
        client: AsyncClient,
    ) -> None:
        """向不存在的卡片添加条目应返回 404。"""
        response = await client.post(
            f"/api/knowledge/card/{make_uuid()}/item",
            json={
                "source_type": "note",
                "source_id": str(make_uuid()),
            },
            headers=_auth_headers(make_uuid()),
        )
        assert response.status_code == 404


class TestListCardItemsRoute:
    """GET /api/knowledge/card/{card_id}/items 端点测试。"""

    async def test_returns_items(
        self,
        client: AsyncClient,
        async_session: AsyncSession,
    ) -> None:
        """应返回卡片的条目列表。"""
        user_id = make_uuid()
        card = await _insert_card(async_session, user_id=user_id)
        await _insert_card_item(async_session, theme_card_id=card.id)
        await _insert_card_item(async_session, theme_card_id=card.id)
        await async_session.commit()

        response = await client.get(
            f"/api/knowledge/card/{card.id}/items",
            headers=_auth_headers(user_id),
        )

        assert response.status_code == 200
        assert len(response.json()["items"]) == 2

    async def test_returns_404_for_other_user_card(
        self,
        client: AsyncClient,
        async_session: AsyncSession,
    ) -> None:
        """查询他人卡片条目应返回 404。"""
        card = await _insert_card(async_session, user_id=make_uuid())
        await async_session.commit()

        response = await client.get(
            f"/api/knowledge/card/{card.id}/items",
            headers=_auth_headers(make_uuid()),
        )
        assert response.status_code == 404


class TestRemoveCardItemRoute:
    """DELETE /api/knowledge/card/{card_id}/item/{item_id} 端点测试。"""

    async def test_removes_item(
        self,
        client: AsyncClient,
        async_session: AsyncSession,
    ) -> None:
        """应成功移除条目并返回 204。"""
        user_id = make_uuid()
        card = await _insert_card(async_session, user_id=user_id)
        item = await _insert_card_item(async_session, theme_card_id=card.id)
        await async_session.commit()

        response = await client.delete(
            f"/api/knowledge/card/{card.id}/item/{item.id}",
            headers=_auth_headers(user_id),
        )
        assert response.status_code == 204

    async def test_returns_404_for_nonexistent_item(
        self,
        client: AsyncClient,
        async_session: AsyncSession,
    ) -> None:
        """移除不存在的条目应返回 404。"""
        user_id = make_uuid()
        card = await _insert_card(async_session, user_id=user_id)
        await async_session.commit()

        response = await client.delete(
            f"/api/knowledge/card/{card.id}/item/{make_uuid()}",
            headers=_auth_headers(user_id),
        )
        assert response.status_code == 404

    async def test_returns_404_for_nonexistent_card(
        self,
        client: AsyncClient,
    ) -> None:
        """从不存在的卡片移除条目应返回 404。"""
        response = await client.delete(
            f"/api/knowledge/card/{make_uuid()}/item/{make_uuid()}",
            headers=_auth_headers(make_uuid()),
        )
        assert response.status_code == 404
