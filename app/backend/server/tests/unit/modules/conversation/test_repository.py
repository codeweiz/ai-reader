"""对话模块仓储层测试，使用真实数据库验证 ConversationRepository 和 MessageRepository。"""

import uuid

from sqlalchemy.ext.asyncio import AsyncSession

from app.modules.conversation.entity import ConversationEntity
from app.modules.conversation.entity_message import MessageEntity
from app.modules.conversation.models import (
    Conversation,
    ConversationCreate,
    ConversationUpdate,
    Message,
    MessageCreate,
)
from app.modules.conversation.repository import ConversationRepository, MessageRepository
from tests.helpers import make_uuid

# -- 辅助函数 --


async def _insert_conversation(
    session: AsyncSession,
    *,
    user_id: uuid.UUID | None = None,
    title: str = "测试对话",
    conversation_type: str = "general",
    **kwargs: object,
) -> ConversationEntity:
    """向数据库插入一条测试对话记录。"""
    entity = ConversationEntity(
        id=kwargs.pop("id", make_uuid()),
        user_id=user_id or make_uuid(),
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


# -- ConversationRepository 测试 --


class TestConversationRepository:
    """验证 ConversationRepository 的 CRUD、所有权过滤和分页行为。"""

    async def test_create_conversation_returns_model(
        self,
        async_session: AsyncSession,
    ) -> None:
        """create 应返回 Conversation 领域模型。"""
        repo = ConversationRepository(async_session)
        user_id = make_uuid()
        data = ConversationCreate(
            title="新对话",
            conversation_type="chat",
        )
        result = await repo.create(data, user_id=user_id)

        assert isinstance(result, Conversation)
        assert result.title == "新对话"
        assert result.conversation_type == "chat"
        assert result.user_id == user_id
        assert result.message_count == 0

    async def test_create_conversation_with_book_id(
        self,
        async_session: AsyncSession,
    ) -> None:
        """create 应支持关联书籍 ID。"""
        repo = ConversationRepository(async_session)
        user_id = make_uuid()
        book_id = make_uuid()
        data = ConversationCreate(
            title="读后对话",
            conversation_type="post_reading",
            book_id=book_id,
        )
        result = await repo.create(data, user_id=user_id)

        assert result.book_id == book_id

    async def test_get_by_id_for_user_matching(
        self,
        async_session: AsyncSession,
    ) -> None:
        """get_by_id_for_user 应返回匹配用户的对话。"""
        user_id = make_uuid()
        entity = await _insert_conversation(async_session, user_id=user_id)

        repo = ConversationRepository(async_session)
        result = await repo.get_by_id_for_user(entity.id, user_id)

        assert result is not None
        assert result.id == entity.id

    async def test_get_by_id_for_user_not_matching(
        self,
        async_session: AsyncSession,
    ) -> None:
        """get_by_id_for_user 对不匹配的用户应返回 None。"""
        entity = await _insert_conversation(async_session, user_id=make_uuid())

        repo = ConversationRepository(async_session)
        result = await repo.get_by_id_for_user(entity.id, make_uuid())

        assert result is None

    async def test_list_for_user_returns_own_conversations(
        self,
        async_session: AsyncSession,
    ) -> None:
        """list_for_user 应仅返回当前用户的对话。"""
        user_a = make_uuid()
        user_b = make_uuid()
        await _insert_conversation(async_session, user_id=user_a, title="A的对话")
        await _insert_conversation(async_session, user_id=user_b, title="B的对话")

        repo = ConversationRepository(async_session)
        items, _ = await repo.list_for_user(user_a, limit=100)

        assert all(item.user_id == user_a for item in items)
        assert any(item.title == "A的对话" for item in items)

    async def test_list_for_user_pagination(
        self,
        async_session: AsyncSession,
    ) -> None:
        """list_for_user 应支持游标分页。"""
        user_id = make_uuid()
        for i in range(4):
            await _insert_conversation(
                async_session,
                user_id=user_id,
                title=f"分页对话{i}",
            )

        repo = ConversationRepository(async_session)
        first_page, has_more = await repo.list_for_user(user_id, limit=2)
        assert len(first_page) == 2
        assert has_more is True

        cursor_id = first_page[-1].id
        second_page, _ = await repo.list_for_user(
            user_id,
            before=cursor_id,
            limit=10,
        )
        cursor_created = first_page[-1].created_at
        for item in second_page:
            assert item.created_at < cursor_created

    async def test_update_conversation(
        self,
        async_session: AsyncSession,
    ) -> None:
        """update 应正确更新对话标题。"""
        user_id = make_uuid()
        entity = await _insert_conversation(
            async_session,
            user_id=user_id,
            title="原标题",
        )

        repo = ConversationRepository(async_session)
        result = await repo.update(entity.id, ConversationUpdate(title="新标题"))

        assert result is not None
        assert result.title == "新标题"

    async def test_update_nonexistent_returns_none(
        self,
        async_session: AsyncSession,
    ) -> None:
        """update 对不存在的对话应返回 None。"""
        repo = ConversationRepository(async_session)
        result = await repo.update(make_uuid(), ConversationUpdate(title="无效"))

        assert result is None


# -- MessageRepository 测试 --


class TestMessageRepository:
    """验证 MessageRepository 的创建和按对话查询行为。"""

    async def test_create_message_returns_model(
        self,
        async_session: AsyncSession,
    ) -> None:
        """create 应返回 Message 领域模型。"""
        conv_entity = await _insert_conversation(async_session)
        repo = MessageRepository(async_session)
        data = MessageCreate(role="user", content="你好")
        result = await repo.create(data, conversation_id=conv_entity.id)

        assert isinstance(result, Message)
        assert result.role == "user"
        assert result.content == "你好"
        assert result.conversation_id == conv_entity.id

    async def test_create_message_with_metadata(
        self,
        async_session: AsyncSession,
    ) -> None:
        """create 应支持附带 metadata。"""
        conv_entity = await _insert_conversation(async_session)
        repo = MessageRepository(async_session)
        data = MessageCreate(
            role="assistant",
            content="回复",
            message_metadata='{"model": "claude"}',
        )
        result = await repo.create(data, conversation_id=conv_entity.id)

        assert result.message_metadata == '{"model": "claude"}'

    async def test_list_by_conversation_returns_messages(
        self,
        async_session: AsyncSession,
    ) -> None:
        """list_by_conversation 应返回指定对话的消息。"""
        conv_a = await _insert_conversation(async_session)
        conv_b = await _insert_conversation(async_session)
        await _insert_message(async_session, conversation_id=conv_a.id, content="消息A")
        await _insert_message(async_session, conversation_id=conv_b.id, content="消息B")

        repo = MessageRepository(async_session)
        items, _ = await repo.list_by_conversation(conv_a.id, limit=100)

        assert all(item.conversation_id == conv_a.id for item in items)
        assert any(item.content == "消息A" for item in items)

    async def test_list_by_conversation_pagination(
        self,
        async_session: AsyncSession,
    ) -> None:
        """list_by_conversation 应支持游标分页。"""
        conv = await _insert_conversation(async_session)
        for i in range(4):
            await _insert_message(
                async_session,
                conversation_id=conv.id,
                content=f"分页消息{i}",
            )

        repo = MessageRepository(async_session)
        first_page, has_more = await repo.list_by_conversation(conv.id, limit=2)
        assert len(first_page) == 2
        assert has_more is True

        cursor_id = first_page[-1].id
        second_page, _ = await repo.list_by_conversation(
            conv.id,
            before=cursor_id,
            limit=10,
        )
        cursor_created = first_page[-1].created_at
        for item in second_page:
            assert item.created_at < cursor_created

    async def test_list_by_conversation_empty(
        self,
        async_session: AsyncSession,
    ) -> None:
        """list_by_conversation 查询无消息的对话应返回空列表。"""
        conv = await _insert_conversation(async_session)

        repo = MessageRepository(async_session)
        items, has_more = await repo.list_by_conversation(conv.id, limit=10)

        assert items == []
        assert has_more is False

    async def test_get_by_id(
        self,
        async_session: AsyncSession,
    ) -> None:
        """get_by_id 应返回指定消息。"""
        conv = await _insert_conversation(async_session)
        msg = await _insert_message(
            async_session,
            conversation_id=conv.id,
            content="可查消息",
        )

        repo = MessageRepository(async_session)
        result = await repo.get_by_id(msg.id)

        assert result is not None
        assert result.id == msg.id
        assert result.content == "可查消息"
