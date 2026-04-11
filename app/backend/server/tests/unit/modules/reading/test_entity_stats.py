"""ReadingStatsEntity 实体定义测试。"""

from app.modules.reading.entity_stats import ReadingStatsEntity


class TestReadingStatsEntity:
    """验证 ReadingStatsEntity 的表定义和字段配置。"""

    def test_tablename_is_reading_stats(self) -> None:
        """表名应为 reading_stats。"""
        assert ReadingStatsEntity.__tablename__ == "reading_stats"

    def test_has_required_columns(self) -> None:
        """应包含所有必需列。"""
        column_names = {c.name for c in ReadingStatsEntity.__table__.columns}
        expected = {
            "id", "user_id", "book_id",
            "sessions_count", "average_speed", "completion_rate",
            "started_at", "completed_at",
            "deleted_at", "created_at", "updated_at",
        }
        assert expected.issubset(column_names)

    def test_user_id_is_indexed(self) -> None:
        """user_id 列应有索引。"""
        col = ReadingStatsEntity.__table__.columns["user_id"]
        assert col.index is True

    def test_book_id_is_indexed(self) -> None:
        """book_id 列应有索引。"""
        col = ReadingStatsEntity.__table__.columns["book_id"]
        assert col.index is True

    def test_user_id_is_not_nullable(self) -> None:
        """user_id 列不可为空。"""
        col = ReadingStatsEntity.__table__.columns["user_id"]
        assert col.nullable is False

    def test_book_id_is_not_nullable(self) -> None:
        """book_id 列不可为空。"""
        col = ReadingStatsEntity.__table__.columns["book_id"]
        assert col.nullable is False

    def test_started_at_is_nullable(self) -> None:
        """started_at 列应为可空。"""
        col = ReadingStatsEntity.__table__.columns["started_at"]
        assert col.nullable is True

    def test_completed_at_is_nullable(self) -> None:
        """completed_at 列应为可空。"""
        col = ReadingStatsEntity.__table__.columns["completed_at"]
        assert col.nullable is True

    def test_deleted_at_is_nullable(self) -> None:
        """deleted_at 应为可空，支持软删除。"""
        col = ReadingStatsEntity.__table__.columns["deleted_at"]
        assert col.nullable is True

    def test_unique_constraint_user_book(self) -> None:
        """应有 user_id + book_id 的联合唯一约束。"""
        constraint_names = {
            c.name for c in ReadingStatsEntity.__table__.constraints
            if hasattr(c, "name") and c.name
        }
        assert "uq_reading_stats_user_book" in constraint_names
