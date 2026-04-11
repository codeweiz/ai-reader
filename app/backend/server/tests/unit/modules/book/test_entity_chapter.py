"""BookChapterEntity 实体定义测试。"""

from app.modules.book.entity_chapter import BookChapterEntity


class TestBookChapterEntity:
    """验证 BookChapterEntity 的表定义和字段配置。"""

    def test_tablename_is_book_chapters(self) -> None:
        """表名应为 book_chapters。"""
        assert BookChapterEntity.__tablename__ == "book_chapters"

    def test_has_required_columns(self) -> None:
        """应包含所有必需列。"""
        column_names = {c.name for c in BookChapterEntity.__table__.columns}
        expected = {
            "id", "book_id", "parent_id", "chapter_index", "depth",
            "title", "word_count", "content_ref",
            "created_at", "updated_at",
        }
        assert expected.issubset(column_names)

    def test_book_id_is_indexed(self) -> None:
        """book_id 列应有索引。"""
        col = BookChapterEntity.__table__.columns["book_id"]
        assert col.index is True

    def test_book_id_is_not_nullable(self) -> None:
        """book_id 列不可为空。"""
        col = BookChapterEntity.__table__.columns["book_id"]
        assert col.nullable is False

    def test_parent_id_is_nullable(self) -> None:
        """parent_id 列应为可空（顶级章节无父级）。"""
        col = BookChapterEntity.__table__.columns["parent_id"]
        assert col.nullable is True

    def test_chapter_index_is_not_nullable(self) -> None:
        """chapter_index 列不可为空。"""
        col = BookChapterEntity.__table__.columns["chapter_index"]
        assert col.nullable is False

    def test_title_is_not_nullable(self) -> None:
        """title 列不可为空。"""
        col = BookChapterEntity.__table__.columns["title"]
        assert col.nullable is False

    def test_content_ref_is_nullable(self) -> None:
        """content_ref 列应为可空。"""
        col = BookChapterEntity.__table__.columns["content_ref"]
        assert col.nullable is True
