"""NoteEntity 实体定义测试。"""

from app.modules.note.entity import NoteEntity


class TestNoteEntity:
    """验证 NoteEntity 的表定义和字段配置。"""

    def test_tablename_is_notes(self) -> None:
        """表名应为 notes。"""
        assert NoteEntity.__tablename__ == "notes"

    def test_has_required_columns(self) -> None:
        """应包含所有必需列。"""
        column_names = {c.name for c in NoteEntity.__table__.columns}
        expected = {
            "id", "user_id", "book_id",
            "chapter_index", "content", "highlight",
            "position_start", "position_end",
            "note_type", "color",
            "deleted_at", "created_at", "updated_at",
        }
        assert expected.issubset(column_names)

    def test_user_id_is_indexed(self) -> None:
        """user_id 列应有索引。"""
        col = NoteEntity.__table__.columns["user_id"]
        assert col.index is True

    def test_book_id_is_indexed(self) -> None:
        """book_id 列应有索引。"""
        col = NoteEntity.__table__.columns["book_id"]
        assert col.index is True

    def test_content_is_not_nullable(self) -> None:
        """content 列不可为空。"""
        col = NoteEntity.__table__.columns["content"]
        assert col.nullable is False

    def test_note_type_is_not_nullable(self) -> None:
        """note_type 列不可为空。"""
        col = NoteEntity.__table__.columns["note_type"]
        assert col.nullable is False

    def test_highlight_is_nullable(self) -> None:
        """highlight 列应为可空。"""
        col = NoteEntity.__table__.columns["highlight"]
        assert col.nullable is True

    def test_position_fields_are_nullable(self) -> None:
        """position_start 和 position_end 应为可空。"""
        for field_name in ("position_start", "position_end"):
            col = NoteEntity.__table__.columns[field_name]
            assert col.nullable is True, f"{field_name} 应为可空"

    def test_deleted_at_is_nullable(self) -> None:
        """deleted_at 应为可空，支持软删除。"""
        col = NoteEntity.__table__.columns["deleted_at"]
        assert col.nullable is True
