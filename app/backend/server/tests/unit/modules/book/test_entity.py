"""BookEntity 实体定义测试。"""

from app.modules.book.entity import BookEntity


class TestBookEntity:
    """验证 BookEntity 的表定义和字段配置。"""

    def test_tablename_is_books(self) -> None:
        """表名应为 books。"""
        assert BookEntity.__tablename__ == "books"

    def test_has_required_columns(self) -> None:
        """应包含所有必需列。"""
        column_names = {c.name for c in BookEntity.__table__.columns}
        expected = {"id", "title", "author", "cover_url", "format", "language",
                    "category", "total_chapters", "file_path", "file_size",
                    "ai_index_status", "owner_id", "created_at", "updated_at"}
        assert expected.issubset(column_names)

    def test_title_is_indexed(self) -> None:
        """title 列应有索引。"""
        title_col = BookEntity.__table__.columns["title"]
        assert title_col.index is True

    def test_owner_id_is_indexed(self) -> None:
        """owner_id 列应有索引。"""
        owner_col = BookEntity.__table__.columns["owner_id"]
        assert owner_col.index is True

    def test_ai_index_status_defaults_to_pending(self) -> None:
        """ai_index_status 默认值应为 pending。"""
        col = BookEntity.__table__.columns["ai_index_status"]
        assert col.server_default.arg == "pending"
