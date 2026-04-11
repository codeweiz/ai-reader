"""对话模块路由测试，使用真实数据库和 HTTP 客户端验证所有端点。"""

import uuid
from uuid import UUID

from httpx import AsyncClient
from sqlalchemy.ext.asyncio import AsyncSession

from app.common.auth import create_access_token
from app.modules.conversation.entity import ConversationEntity
from app.modules.conversation.entity_message import MessageEntity
from tests.helpers import make_uuid


def _auth_headers(user_id: UUID) -> dict[str, str]:
    """生成带 JWT 的认证请求头。"""
    token = create_access_token(user_id)
    return {"Authorization": f"Bearer {token}"}


async def _insert_conversation(
    session: AsyncSession,
    *,
    user_id: uuid.UUID,
    title: str = "测试对话",
    conversation_type: str = "general",
    **kwargs: object,
) -> ConversationEntity:
    """向数据库插入一条测试对话记录。"""
    entity = ConversationEntity(
        id=kwargs.pop("id", make_uuid()),
        user_id=user_id,
        title=title,
        conversation_type=conversation_type,
        message_count=kwargs.pop("message_count", 0),
        **kwargs,
    )
    session.add(entity)
    await session.flush()
    return entity


async def _insert_message(
    session: AsyncSession,
    *,
    conversation_id: uuid.UUID,
    role: str = "user",
    content: str = "测试消息",
    **kwargs: object,
) -> MessageEntity:
    """向数据库插入一条测试消息记录。"""
    entity = MessageEntity(
        id=kwargs.pop("id", make_uuid()),
        conversation_id=conversation_id,
        role=role,
        content=content,
        **kwargs,
    )
    session.add(entity)
    await session.flush()
    return entity


# -- 对话路由测试 --


class TestCreateConversationRoute:
    """POST /api/conversation 端点测试。"""

    async def test_creates_conversation(self, client: AsyncClient) -> None:
        """应成功创建对话并返回 200。"""
        user_id = make_uuid()
        book_id = make_uuid()
        response = await client.post(
            "/api/conversation",
            json={
                "title": "新对话",
                "conversation_type": "chat",
                "book_id": str(book_id),
            },
            headers=_auth_headers(user_id),
        )

        assert response.status_code == 200
        body = response.json()
        assert body["title"] == "新对话"
        assert body["conversation_type"] == "chat"
        assert body["user_id"] == str(user_id)
        assert body["book_id"] == str(book_id)

    async def test_creates_conversation_minimal(self, client: AsyncClient) -> None:
        """仅提供默认字段应成功创建。"""
        response = await client.post(
            "/api/conversation",
            json={},
            headers=_auth_headers(make_uuid()),
        )

        assert response.status_code == 200
        body = response.json()
        assert body["conversation_type"] == "general"

    async def test_requires_auth(self, client: AsyncClient) -> None:
        """未认证应返回 422（缺少 Authorization 头）。"""
        response = await client.post(
            "/api/conversation",
            json={"title": "无认证"},
        )
        assert response.status_code == 422


class TestListConversationsRoute:
    """GET /api/conversation 端点测试。"""

    async def test_returns_user_conversations(
        self,
        client: AsyncClient,
        async_session: AsyncSession,
    ) -> None:
        """应返回当前用户的对话列表。"""
        user_id = make_uuid()
        await _insert_conversation(async_session, user_id=user_id, title="对话A")
        await _insert_conversation(async_session, user_id=user_id, title="对话B")
        await _insert_conversation(async_session, user_id=make_uuid(), title="他人")
        await async_session.commit()

        response = await client.get(
            "/api/conversation",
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
            await _insert_conversation(async_session, user_id=user_id)
        await async_session.commit()

        response = await client.get(
            "/api/conversation",
            params={"limit": 2},
            headers=_auth_headers(user_id),
        )

        assert response.status_code == 200
        body = response.json()
        assert len(body["items"]) == 2
        assert body["has_more"] is True


class TestGetConversationRoute:
    """GET /api/conversation/{conv_id} 端点测试。"""

    async def test_returns_conversation(
        self,
        client: AsyncClient,
        async_session: AsyncSession,
    ) -> None:
        """应返回指定对话。"""
        user_id = make_uuid()
        entity = await _insert_conversation(
            async_session,
            user_id=user_id,
            title="详情对话",
        )
        await async_session.commit()

        response = await client.get(
            f"/api/conversation/{entity.id}",
            headers=_auth_headers(user_id),
        )

        assert response.status_code == 200
        assert response.json()["title"] == "详情对话"

    async def test_returns_404_for_nonexistent(self, client: AsyncClient) -> None:
        """不存在时应返回 404。"""
        response = await client.get(
            f"/api/conversation/{make_uuid()}",
            headers=_auth_headers(make_uuid()),
        )
        assert response.status_code == 404

    async def test_returns_404_for_other_user(
        self,
        client: AsyncClient,
        async_session: AsyncSession,
    ) -> None:
        """查看他人对话应返回 404。"""
        entity = await _insert_conversation(async_session, user_id=make_uuid())
        await async_session.commit()

        response = await client.get(
            f"/api/conversation/{entity.id}",
            headers=_auth_headers(make_uuid()),
        )
        assert response.status_code == 404


class TestUpdateConversationRoute:
    """PUT /api/conversation/{conv_id} 端点测试。"""

    async def test_updates_conversation(
        self,
        client: AsyncClient,
        async_session: AsyncSession,
    ) -> None:
        """应成功更新对话标题。"""
        user_id = make_uuid()
        entity = await _insert_conversation(
            async_session,
            user_id=user_id,
            title="原标题",
        )
        await async_session.commit()

        response = await client.put(
            f"/api/conversation/{entity.id}",
            json={"title": "新标题"},
            headers=_auth_headers(user_id),
        )

        assert response.status_code == 200
        assert response.json()["title"] == "新标题"

    async def test_returns_404_for_nonexistent(self, client: AsyncClient) -> None:
        """更新不存在的对话应返回 404。"""
        response = await client.put(
            f"/api/conversation/{make_uuid()}",
            json={"title": "无效"},
            headers=_auth_headers(make_uuid()),
        )
        assert response.status_code == 404

    async def test_returns_404_for_other_user(
        self,
        client: AsyncClient,
        async_session: AsyncSession,
    ) -> None:
        """更新他人对话应返回 404。"""
        entity = await _insert_conversation(async_session, user_id=make_uuid())
        await async_session.commit()

        response = await client.put(
            f"/api/conversation/{entity.id}",
            json={"title": "无权"},
            headers=_auth_headers(make_uuid()),
        )
        assert response.status_code == 404


# -- 消息路由测试 --


class TestSendMessageRoute:
    """POST /api/conversation/{conv_id}/message 端点测试。"""

    async def test_sends_message(
        self,
        client: AsyncClient,
        async_session: AsyncSession,
    ) -> None:
        """应成功发送消息。"""
        user_id = make_uuid()
        conv = await _insert_conversation(async_session, user_id=user_id)
        await async_session.commit()

        response = await client.post(
            f"/api/conversation/{conv.id}/message",
            json={
                "role": "user",
                "content": "你好",
                "metadata": '{"source": "test"}',
            },
            headers=_auth_headers(user_id),
        )

        assert response.status_code == 200
        body = response.json()
        assert body["role"] == "user"
        assert body["content"] == "你好"
        assert body["conversation_id"] == str(conv.id)
        assert body["message_metadata"] == '{"source": "test"}'

    async def test_returns_404_for_nonexistent_conversation(
        self,
        client: AsyncClient,
    ) -> None:
        """向不存在的对话发送消息应返回 404。"""
        response = await client.post(
            f"/api/conversation/{make_uuid()}/message",
            json={"role": "user", "content": "无效"},
            headers=_auth_headers(make_uuid()),
        )
        assert response.status_code == 404

    async def test_returns_404_for_other_user_conversation(
        self,
        client: AsyncClient,
        async_session: AsyncSession,
    ) -> None:
        """向他人对话发送消息应返回 404。"""
        conv = await _insert_conversation(async_session, user_id=make_uuid())
        await async_session.commit()

        response = await client.post(
            f"/api/conversation/{conv.id}/message",
            json={"role": "user", "content": "无权"},
            headers=_auth_headers(make_uuid()),
        )
        assert response.status_code == 404


class TestListMessagesRoute:
    """GET /api/conversation/{conv_id}/messages 端点测试。"""

    async def test_returns_messages(
        self,
        client: AsyncClient,
        async_session: AsyncSession,
    ) -> None:
        """应返回对话的消息列表。"""
        user_id = make_uuid()
        conv = await _insert_conversation(async_session, user_id=user_id)
        await _insert_message(async_session, conversation_id=conv.id, content="消息1")
        await _insert_message(async_session, conversation_id=conv.id, content="消息2")
        await async_session.commit()

        response = await client.get(
            f"/api/conversation/{conv.id}/messages",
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
        conv = await _insert_conversation(async_session, user_id=user_id)
        for i in range(3):
            await _insert_message(
                async_session,
                conversation_id=conv.id,
                content=f"消息{i}",
            )
        await async_session.commit()

        response = await client.get(
            f"/api/conversation/{conv.id}/messages",
            params={"limit": 2},
            headers=_auth_headers(user_id),
        )

        assert response.status_code == 200
        body = response.json()
        assert len(body["items"]) == 2
        assert body["has_more"] is True

    async def test_returns_404_for_other_user(
        self,
        client: AsyncClient,
        async_session: AsyncSession,
    ) -> None:
        """查询他人对话消息应返回 404。"""
        conv = await _insert_conversation(async_session, user_id=make_uuid())
        await async_session.commit()

        response = await client.get(
            f"/api/conversation/{conv.id}/messages",
            headers=_auth_headers(make_uuid()),
        )
        assert response.status_code == 404
