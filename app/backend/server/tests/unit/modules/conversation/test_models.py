"""对话模块领域模型测试。"""

import uuid
from datetime import UTC, datetime

from app.modules.conversation.models import (
    Conversation,
    ConversationCreate,
    ConversationUpdate,
    Message,
    MessageCreate,
)


class TestConversation:
    """验证 Conversation 领域模型。"""

    def test_conversation_from_dict(self) -> None:
        """Conversation 应能从字典构造。"""
        now = datetime.now(UTC)
        data = {
            "id": uuid.uuid4(),
            "user_id": uuid.uuid4(),
            "book_id": uuid.uuid4(),
            "title": "关于存在主义的讨论",
            "conversation_type": "post_reading",
            "context_data": '{"chapter": 5}',
            "message_count": 10,
            "last_message_at": now,
            "created_at": now,
            "updated_at": now,
        }
        conv = Conversation(**data)
        assert conv.title == "关于存在主义的讨论"
        assert conv.conversation_type == "post_reading"
        assert conv.message_count == 10

    def test_conversation_nullable_fields(self) -> None:
        """Conversation 的可选字段应接受 None。"""
        now = datetime.now(UTC)
        conv = Conversation(
            id=uuid.uuid4(),
            user_id=uuid.uuid4(),
            book_id=None,
            title=None,
            conversation_type="general",
            context_data=None,
            message_count=0,
            last_message_at=None,
            created_at=now,
            updated_at=now,
        )
        assert conv.book_id is None
        assert conv.title is None
        assert conv.context_data is None
        assert conv.last_message_at is None


class TestConversationCreate:
    """验证 ConversationCreate 模型。"""

    def test_minimal_creation(self) -> None:
        """仅提供必需字段应能创建。"""
        data = ConversationCreate()
        assert data.conversation_type == "general"
        assert data.book_id is None
        assert data.title is None

    def test_full_creation(self) -> None:
        """提供所有字段应能创建。"""
        book_id = uuid.uuid4()
        data = ConversationCreate(
            book_id=book_id,
            title="深度解读",
            conversation_type="post_reading",
            context_data='{"key": "value"}',
        )
        assert data.book_id == book_id
        assert data.title == "深度解读"
        assert data.conversation_type == "post_reading"


class TestConversationUpdate:
    """验证 ConversationUpdate 模型。"""

    def test_partial_update(self) -> None:
        """ConversationUpdate 应支持部分更新。"""
        data = ConversationUpdate(title="新标题")
        dumped = data.model_dump(exclude_unset=True)
        assert "title" in dumped
        assert dumped["title"] == "新标题"

    def test_empty_update(self) -> None:
        """不设置任何字段时 exclude_unset 应为空。"""
        data = ConversationUpdate()
        dumped = data.model_dump(exclude_unset=True)
        assert len(dumped) == 0


class TestMessage:
    """验证 Message 领域模型。"""

    def test_message_from_dict(self) -> None:
        """Message 应能从字典构造。"""
        now = datetime.now(UTC)
        data = {
            "id": uuid.uuid4(),
            "conversation_id": uuid.uuid4(),
            "role": "user",
            "content": "这本书讲了什么？",
            "message_metadata": '{"tokens": 15}',
            "created_at": now,
        }
        msg = Message(**data)
        assert msg.role == "user"
        assert msg.content == "这本书讲了什么？"

    def test_message_nullable_fields(self) -> None:
        """Message 的可选字段应接受 None。"""
        now = datetime.now(UTC)
        msg = Message(
            id=uuid.uuid4(),
            conversation_id=uuid.uuid4(),
            role="assistant",
            content="让我为你解读",
            message_metadata=None,
            created_at=now,
        )
        assert msg.message_metadata is None


class TestMessageCreate:
    """验证 MessageCreate 模型。"""

    def test_minimal_creation(self) -> None:
        """仅提供必需字段应能创建。"""
        data = MessageCreate(role="user", content="你好")
        assert data.role == "user"
        assert data.content == "你好"
        assert data.message_metadata is None

    def test_full_creation(self) -> None:
        """提供所有字段应能创建。"""
        data = MessageCreate(
            role="assistant",
            content="我来帮你解读",
            message_metadata='{"model": "claude"}',
        )
        assert data.message_metadata == '{"model": "claude"}'
