"""ConversationEntity 实体定义测试。"""

from app.modules.conversation.entity import ConversationEntity


class TestConversationEntity:
    """验证 ConversationEntity 的表定义和字段配置。"""

    def test_tablename_is_conversations(self) -> None:
        """表名应为 conversations。"""
        assert ConversationEntity.__tablename__ == "conversations"

    def test_has_required_columns(self) -> None:
        """应包含所有必需列。"""
        column_names = {c.name for c in ConversationEntity.__table__.columns}
        expected = {
            "id", "user_id", "book_id",
            "title", "conversation_type", "context_data",
            "message_count", "last_message_at",
            "created_at", "updated_at",
        }
        assert expected.issubset(column_names)

    def test_user_id_is_indexed(self) -> None:
        """user_id 列应有索引。"""
        col = ConversationEntity.__table__.columns["user_id"]
        assert col.index is True

    def test_user_id_is_not_nullable(self) -> None:
        """user_id 列不可为空。"""
        col = ConversationEntity.__table__.columns["user_id"]
        assert col.nullable is False

    def test_book_id_is_nullable(self) -> None:
        """book_id 列应为可空（非书籍相关对话无需关联）。"""
        col = ConversationEntity.__table__.columns["book_id"]
        assert col.nullable is True

    def test_conversation_type_is_not_nullable(self) -> None:
        """conversation_type 列不可为空。"""
        col = ConversationEntity.__table__.columns["conversation_type"]
        assert col.nullable is False

    def test_title_is_nullable(self) -> None:
        """title 列应为可空。"""
        col = ConversationEntity.__table__.columns["title"]
        assert col.nullable is True

    def test_context_data_is_nullable(self) -> None:
        """context_data 列应为可空。"""
        col = ConversationEntity.__table__.columns["context_data"]
        assert col.nullable is True

    def test_last_message_at_is_nullable(self) -> None:
        """last_message_at 列应为可空（新建对话无消息）。"""
        col = ConversationEntity.__table__.columns["last_message_at"]
        assert col.nullable is True
