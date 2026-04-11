"""MessageEntity 实体定义测试。"""

from app.modules.conversation.entity_message import MessageEntity


class TestMessageEntity:
    """验证 MessageEntity 的表定义和字段配置。"""

    def test_tablename_is_messages(self) -> None:
        """表名应为 messages。"""
        assert MessageEntity.__tablename__ == "messages"

    def test_has_required_columns(self) -> None:
        """应包含所有必需列。"""
        column_names = {c.name for c in MessageEntity.__table__.columns}
        expected = {
            "id", "conversation_id", "role", "content",
            "metadata", "created_at",
        }
        assert expected.issubset(column_names)

    def test_conversation_id_is_indexed(self) -> None:
        """conversation_id 列应有索引。"""
        col = MessageEntity.__table__.columns["conversation_id"]
        assert col.index is True

    def test_conversation_id_is_not_nullable(self) -> None:
        """conversation_id 列不可为空。"""
        col = MessageEntity.__table__.columns["conversation_id"]
        assert col.nullable is False

    def test_role_is_not_nullable(self) -> None:
        """role 列不可为空。"""
        col = MessageEntity.__table__.columns["role"]
        assert col.nullable is False

    def test_content_is_not_nullable(self) -> None:
        """content 列不可为空。"""
        col = MessageEntity.__table__.columns["content"]
        assert col.nullable is False

    def test_metadata_is_nullable(self) -> None:
        """metadata 列应为可空。"""
        col = MessageEntity.__table__.columns["metadata"]
        assert col.nullable is True

    def test_metadata_column_name_in_database(self) -> None:
        """数据库列名应为 metadata（Python 属性名为 message_metadata 避免冲突）。"""
        column_names = {c.name for c in MessageEntity.__table__.columns}
        assert "metadata" in column_names

    def test_python_attribute_is_message_metadata(self) -> None:
        """Python 属性名应为 message_metadata 避免与 SQLAlchemy 内部属性冲突。"""
        # 验证 message_metadata 属性存在于 mapper 的列属性中
        mapper_attrs = {attr.key for attr in MessageEntity.__mapper__.column_attrs}
        assert "message_metadata" in mapper_attrs

    def test_no_updated_at_column(self) -> None:
        """消息不可变，不应有 updated_at 列。"""
        column_names = {c.name for c in MessageEntity.__table__.columns}
        assert "updated_at" not in column_names

    def test_created_at_has_server_default(self) -> None:
        """created_at 应有服务端默认值。"""
        col = MessageEntity.__table__.columns["created_at"]
        assert col.server_default is not None

    def test_created_at_is_not_nullable(self) -> None:
        """created_at 列不可为空。"""
        col = MessageEntity.__table__.columns["created_at"]
        assert col.nullable is False
