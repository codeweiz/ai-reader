"""对话模块服务层测试，使用真实数据库验证 ConversationService 的业务逻辑。"""

import uuid

import pytest
from sqlalchemy.ext.asyncio import AsyncSession

from app.core.exceptions import NotFoundError
from app.modules.conversation.entity import ConversationEntity
from app.modules.conversation.entity_message import MessageEntity
from app.modules.conversation.models import (
    ConversationCreate,
    ConversationUpdate,
    MessageCreate,
)
from app.modules.conversation.repository import ConversationRepository, MessageRepository
from app.modules.conversation.service import ConversationService
from tests.helpers import make_uuid

# -- 辅助函数 --


def _make_service(session: AsyncSession) -> ConversationService:
    """创建 ConversationService 实例。"""
    conv_repo = ConversationRepository(session)
    msg_repo = MessageRepository(session)
    return ConversationService(conv_repo, msg_repo)


async def _insert_conversation(
    session: AsyncSession,
    *,
    user_id: uuid.UUID,
    title: str = "测试对话",
    conversation_type: str = "general",
) -> ConversationEntity:
    """直接向数据库插入对话实体。"""
    entity = ConversationEntity(
        id=make_uuid(),
        user_id=user_id,
        title=title,
        conversation_type=conversation_type,
        message_count=0,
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
) -> MessageEntity:
    """直接向数据库插入消息实体。"""
    entity = MessageEntity(
        id=make_uuid(),
        conversation_id=conversation_id,
        role=role,
        content=content,
    )
    session.add(entity)
    await session.flush()
    return entity


# -- 对话服务测试 --


class TestConversationServiceConversation:
    """验证 ConversationService 的对话相关业务逻辑。"""

    async def test_create_conversation(self, async_session: AsyncSession) -> None:
        """create_conversation 应创建并返回对话。"""
        service = _make_service(async_session)
        user_id = make_uuid()
        data = ConversationCreate(title="新建对话", conversation_type="chat")

        result = await service.create_conversation(user_id, data)

        assert result.title == "新建对话"
        assert result.conversation_type == "chat"
        assert result.user_id == user_id

    async def test_get_conversation_existing(
        self,
        async_session: AsyncSession,
    ) -> None:
        """get_conversation 应返回存在的对话。"""
        user_id = make_uuid()
        entity = await _insert_conversation(async_session, user_id=user_id)
        service = _make_service(async_session)

        result = await service.get_conversation(user_id, entity.id)

        assert result.id == entity.id
        assert result.title == "测试对话"

    async def test_get_conversation_not_found_raises(
        self,
        async_session: AsyncSession,
    ) -> None:
        """get_conversation 查询不存在的对话应抛出 NotFoundError。"""
        service = _make_service(async_session)
        with pytest.raises(NotFoundError):
            await service.get_conversation(make_uuid(), make_uuid())

    async def test_get_conversation_wrong_user_raises(
        self,
        async_session: AsyncSession,
    ) -> None:
        """get_conversation 查询其他用户的对话应抛出 NotFoundError。"""
        entity = await _insert_conversation(async_session, user_id=make_uuid())
        service = _make_service(async_session)

        with pytest.raises(NotFoundError):
            await service.get_conversation(make_uuid(), entity.id)

    async def test_list_conversations(self, async_session: AsyncSession) -> None:
        """list_conversations 应返回用户的对话列表。"""
        user_id = make_uuid()
        await _insert_conversation(async_session, user_id=user_id, title="对话1")
        await _insert_conversation(async_session, user_id=user_id, title="对话2")
        await _insert_conversation(async_session, user_id=make_uuid(), title="他人")

        service = _make_service(async_session)
        items, _ = await service.list_conversations(user_id, limit=100)

        assert len(items) == 2
        assert all(item.user_id == user_id for item in items)

    async def test_update_conversation(self, async_session: AsyncSession) -> None:
        """update_conversation 应更新对话标题。"""
        user_id = make_uuid()
        entity = await _insert_conversation(
            async_session,
            user_id=user_id,
            title="原标题",
        )

        service = _make_service(async_session)
        result = await service.update_conversation(
            user_id,
            entity.id,
            ConversationUpdate(title="新标题"),
        )

        assert result.title == "新标题"

    async def test_update_conversation_not_found_raises(
        self,
        async_session: AsyncSession,
    ) -> None:
        """update_conversation 更新不存在的对话应抛出 NotFoundError。"""
        service = _make_service(async_session)
        with pytest.raises(NotFoundError):
            await service.update_conversation(
                make_uuid(),
                make_uuid(),
                ConversationUpdate(title="无效"),
            )

    async def test_update_conversation_wrong_user_raises(
        self,
        async_session: AsyncSession,
    ) -> None:
        """update_conversation 更新其他用户的对话应抛出 NotFoundError。"""
        entity = await _insert_conversation(async_session, user_id=make_uuid())
        service = _make_service(async_session)

        with pytest.raises(NotFoundError):
            await service.update_conversation(
                make_uuid(),
                entity.id,
                ConversationUpdate(title="无权"),
            )


# -- 消息服务测试 --


class TestConversationServiceMessage:
    """验证 ConversationService 的消息相关业务逻辑。"""

    async def test_send_message(self, async_session: AsyncSession) -> None:
        """send_message 应创建并返回消息。"""
        user_id = make_uuid()
        conv = await _insert_conversation(async_session, user_id=user_id)

        service = _make_service(async_session)
        data = MessageCreate(role="user", content="你好世界")
        result = await service.send_message(user_id, conv.id, data)

        assert result.role == "user"
        assert result.content == "你好世界"
        assert result.conversation_id == conv.id

    async def test_send_message_conversation_not_found_raises(
        self,
        async_session: AsyncSession,
    ) -> None:
        """send_message 向不存在的对话发送消息应抛出 NotFoundError。"""
        service = _make_service(async_session)
        with pytest.raises(NotFoundError):
            await service.send_message(
                make_uuid(),
                make_uuid(),
                MessageCreate(role="user", content="无效"),
            )

    async def test_send_message_wrong_user_raises(
        self,
        async_session: AsyncSession,
    ) -> None:
        """send_message 向他人对话发送消息应抛出 NotFoundError。"""
        conv = await _insert_conversation(async_session, user_id=make_uuid())
        service = _make_service(async_session)

        with pytest.raises(NotFoundError):
            await service.send_message(
                make_uuid(),
                conv.id,
                MessageCreate(role="user", content="无权"),
            )

    async def test_list_messages(self, async_session: AsyncSession) -> None:
        """list_messages 应返回对话的消息列表。"""
        user_id = make_uuid()
        conv = await _insert_conversation(async_session, user_id=user_id)
        await _insert_message(async_session, conversation_id=conv.id, content="消息1")
        await _insert_message(async_session, conversation_id=conv.id, content="消息2")

        service = _make_service(async_session)
        items, _ = await service.list_messages(user_id, conv.id, limit=100)

        assert len(items) == 2
        assert all(item.conversation_id == conv.id for item in items)

    async def test_list_messages_conversation_not_found_raises(
        self,
        async_session: AsyncSession,
    ) -> None:
        """list_messages 查询不存在的对话消息应抛出 NotFoundError。"""
        service = _make_service(async_session)
        with pytest.raises(NotFoundError):
            await service.list_messages(make_uuid(), make_uuid(), limit=10)

    async def test_list_messages_wrong_user_raises(
        self,
        async_session: AsyncSession,
    ) -> None:
        """list_messages 查询他人对话消息应抛出 NotFoundError。"""
        conv = await _insert_conversation(async_session, user_id=make_uuid())
        service = _make_service(async_session)

        with pytest.raises(NotFoundError):
            await service.list_messages(make_uuid(), conv.id, limit=10)
