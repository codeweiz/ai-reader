"""ReadingProgressEntity 实体定义测试。"""

from app.modules.reading.entity import ReadingProgressEntity


class TestReadingProgressEntity:
    """验证 ReadingProgressEntity 的表定义和字段配置。"""

    def test_tablename_is_reading_progress(self) -> None:
        """表名应为 reading_progress。"""
        assert ReadingProgressEntity.__tablename__ == "reading_progress"

    def test_has_required_columns(self) -> None:
        """应包含所有必需列。"""
        column_names = {c.name for c in ReadingProgressEntity.__table__.columns}
        expected = {
            "id", "user_id", "book_id",
            "current_chapter", "current_position",
            "total_reading_seconds", "last_read_at",
            "deleted_at", "created_at", "updated_at",
        }
        assert expected.issubset(column_names)

    def test_user_id_is_indexed(self) -> None:
        """user_id 列应有索引。"""
        col = ReadingProgressEntity.__table__.columns["user_id"]
        assert col.index is True

    def test_book_id_is_indexed(self) -> None:
        """book_id 列应有索引。"""
        col = ReadingProgressEntity.__table__.columns["book_id"]
        assert col.index is True

    def test_user_id_is_not_nullable(self) -> None:
        """user_id 列不可为空。"""
        col = ReadingProgressEntity.__table__.columns["user_id"]
        assert col.nullable is False

    def test_book_id_is_not_nullable(self) -> None:
        """book_id 列不可为空。"""
        col = ReadingProgressEntity.__table__.columns["book_id"]
        assert col.nullable is False

    def test_last_read_at_is_not_nullable(self) -> None:
        """last_read_at 列不可为空。"""
        col = ReadingProgressEntity.__table__.columns["last_read_at"]
        assert col.nullable is False

    def test_deleted_at_is_nullable(self) -> None:
        """deleted_at 应为可空，支持软删除。"""
        col = ReadingProgressEntity.__table__.columns["deleted_at"]
        assert col.nullable is True

    def test_unique_constraint_user_book(self) -> None:
        """应有 user_id + book_id 的联合唯一约束。"""
        constraint_names = {
            c.name for c in ReadingProgressEntity.__table__.constraints
            if hasattr(c, "name") and c.name
        }
        assert "uq_reading_progress_user_book" in constraint_names
