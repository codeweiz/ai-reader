"""BookEmbeddingEntity 实体定义测试。"""

from app.modules.book.entity_embedding import BookEmbeddingEntity


class TestBookEmbeddingEntity:
    """验证 BookEmbeddingEntity 的表定义和字段配置。"""

    def test_tablename_is_book_embeddings(self) -> None:
        """表名应为 book_embeddings。"""
        assert BookEmbeddingEntity.__tablename__ == "book_embeddings"

    def test_has_required_columns(self) -> None:
        """应包含所有必需列。"""
        column_names = {c.name for c in BookEmbeddingEntity.__table__.columns}
        expected = {
            "id", "book_id", "qdrant_collection", "model_name",
            "chunk_count", "status", "error_message",
            "created_at", "updated_at",
        }
        assert expected.issubset(column_names)

    def test_book_id_is_unique(self) -> None:
        """book_id 列应有唯一约束（一本书只有一个向量索引）。"""
        col = BookEmbeddingEntity.__table__.columns["book_id"]
        assert col.unique is True

    def test_book_id_is_indexed(self) -> None:
        """book_id 列应有索引。"""
        col = BookEmbeddingEntity.__table__.columns["book_id"]
        assert col.index is True

    def test_book_id_is_not_nullable(self) -> None:
        """book_id 列不可为空。"""
        col = BookEmbeddingEntity.__table__.columns["book_id"]
        assert col.nullable is False

    def test_status_defaults_to_pending(self) -> None:
        """status 默认值应为 pending。"""
        col = BookEmbeddingEntity.__table__.columns["status"]
        assert col.server_default.arg == "pending"

    def test_error_message_is_nullable(self) -> None:
        """error_message 列应为可空（仅失败时有值）。"""
        col = BookEmbeddingEntity.__table__.columns["error_message"]
        assert col.nullable is True

    def test_qdrant_collection_is_not_nullable(self) -> None:
        """qdrant_collection 列不可为空。"""
        col = BookEmbeddingEntity.__table__.columns["qdrant_collection"]
        assert col.nullable is False

    def test_model_name_is_not_nullable(self) -> None:
        """model_name 列不可为空。"""
        col = BookEmbeddingEntity.__table__.columns["model_name"]
        assert col.nullable is False
