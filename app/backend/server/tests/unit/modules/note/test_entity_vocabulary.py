"""VocabularyEntity 实体定义测试。"""

from app.modules.note.entity_vocabulary import VocabularyEntity


class TestVocabularyEntity:
    """验证 VocabularyEntity 的表定义和字段配置。"""

    def test_tablename_is_vocabulary(self) -> None:
        """表名应为 vocabulary。"""
        assert VocabularyEntity.__tablename__ == "vocabulary"

    def test_has_required_columns(self) -> None:
        """应包含所有必需列。"""
        column_names = {c.name for c in VocabularyEntity.__table__.columns}
        expected = {
            "id", "user_id", "book_id",
            "word", "context_sentence", "chapter_index", "position",
            "definition", "phonetic", "part_of_speech",
            "mastery_level", "review_count", "next_review_at",
            "deleted_at", "created_at", "updated_at",
        }
        assert expected.issubset(column_names)

    def test_user_id_is_indexed(self) -> None:
        """user_id 列应有索引。"""
        col = VocabularyEntity.__table__.columns["user_id"]
        assert col.index is True

    def test_book_id_is_indexed(self) -> None:
        """book_id 列应有索引。"""
        col = VocabularyEntity.__table__.columns["book_id"]
        assert col.index is True

    def test_word_is_not_nullable(self) -> None:
        """word 列不可为空。"""
        col = VocabularyEntity.__table__.columns["word"]
        assert col.nullable is False

    def test_mastery_level_defaults_to_new(self) -> None:
        """mastery_level 默认值应为 new。"""
        col = VocabularyEntity.__table__.columns["mastery_level"]
        assert col.server_default.arg == "new"

    def test_mastery_level_is_not_nullable(self) -> None:
        """mastery_level 列不可为空。"""
        col = VocabularyEntity.__table__.columns["mastery_level"]
        assert col.nullable is False

    def test_optional_fields_are_nullable(self) -> None:
        """可选字段应为可空。"""
        nullable_fields = [
            "context_sentence", "chapter_index", "position",
            "definition", "phonetic", "part_of_speech", "next_review_at",
        ]
        for field_name in nullable_fields:
            col = VocabularyEntity.__table__.columns[field_name]
            assert col.nullable is True, f"{field_name} 应为可空"

    def test_deleted_at_is_nullable(self) -> None:
        """deleted_at 应为可空，支持软删除。"""
        col = VocabularyEntity.__table__.columns["deleted_at"]
        assert col.nullable is True
