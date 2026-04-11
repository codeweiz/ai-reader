"""BookmarkEntity 实体定义测试。"""

from app.modules.reading.entity_bookmark import BookmarkEntity


class TestBookmarkEntity:
    """验证 BookmarkEntity 的表定义和字段配置。"""

    def test_tablename_is_bookmarks(self) -> None:
        """表名应为 bookmarks。"""
        assert BookmarkEntity.__tablename__ == "bookmarks"

    def test_has_required_columns(self) -> None:
        """应包含所有必需列。"""
        column_names = {c.name for c in BookmarkEntity.__table__.columns}
        expected = {
            "id", "user_id", "book_id",
            "chapter_index", "position", "title", "color",
            "deleted_at", "created_at", "updated_at",
        }
        assert expected.issubset(column_names)

    def test_user_id_is_indexed(self) -> None:
        """user_id 列应有索引。"""
        col = BookmarkEntity.__table__.columns["user_id"]
        assert col.index is True

    def test_book_id_is_indexed(self) -> None:
        """book_id 列应有索引。"""
        col = BookmarkEntity.__table__.columns["book_id"]
        assert col.index is True

    def test_position_is_not_nullable(self) -> None:
        """position 列不可为空。"""
        col = BookmarkEntity.__table__.columns["position"]
        assert col.nullable is False

    def test_chapter_index_is_nullable(self) -> None:
        """chapter_index 列应为可空。"""
        col = BookmarkEntity.__table__.columns["chapter_index"]
        assert col.nullable is True

    def test_title_is_nullable(self) -> None:
        """title 列应为可空。"""
        col = BookmarkEntity.__table__.columns["title"]
        assert col.nullable is True

    def test_color_is_nullable(self) -> None:
        """color 列应为可空。"""
        col = BookmarkEntity.__table__.columns["color"]
        assert col.nullable is True

    def test_deleted_at_is_nullable(self) -> None:
        """deleted_at 应为可空，支持软删除。"""
        col = BookmarkEntity.__table__.columns["deleted_at"]
        assert col.nullable is True
