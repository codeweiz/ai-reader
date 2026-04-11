"""KnowledgeLinkEntity 实体定义测试。"""

from app.modules.knowledge.entity import KnowledgeLinkEntity


class TestKnowledgeLinkEntity:
    """验证 KnowledgeLinkEntity 的表定义和字段配置。"""

    def test_tablename_is_knowledge_links(self) -> None:
        """表名应为 knowledge_links。"""
        assert KnowledgeLinkEntity.__tablename__ == "knowledge_links"

    def test_has_required_columns(self) -> None:
        """应包含所有必需列。"""
        column_names = {c.name for c in KnowledgeLinkEntity.__table__.columns}
        expected = {
            "id", "user_id",
            "source_type", "source_id",
            "target_type", "target_id",
            "relationship_type", "similarity_score", "description",
            "created_at", "updated_at",
        }
        assert expected.issubset(column_names)

    def test_user_id_is_indexed(self) -> None:
        """user_id 列应有索引。"""
        col = KnowledgeLinkEntity.__table__.columns["user_id"]
        assert col.index is True

    def test_user_id_is_not_nullable(self) -> None:
        """user_id 列不可为空。"""
        col = KnowledgeLinkEntity.__table__.columns["user_id"]
        assert col.nullable is False

    def test_source_fields_are_not_nullable(self) -> None:
        """source_type 和 source_id 不可为空。"""
        for field_name in ("source_type", "source_id"):
            col = KnowledgeLinkEntity.__table__.columns[field_name]
            assert col.nullable is False, f"{field_name} 应不可为空"

    def test_target_fields_are_not_nullable(self) -> None:
        """target_type 和 target_id 不可为空。"""
        for field_name in ("target_type", "target_id"):
            col = KnowledgeLinkEntity.__table__.columns[field_name]
            assert col.nullable is False, f"{field_name} 应不可为空"

    def test_relationship_type_is_not_nullable(self) -> None:
        """relationship_type 列不可为空。"""
        col = KnowledgeLinkEntity.__table__.columns["relationship_type"]
        assert col.nullable is False

    def test_similarity_score_is_nullable(self) -> None:
        """similarity_score 列应为可空。"""
        col = KnowledgeLinkEntity.__table__.columns["similarity_score"]
        assert col.nullable is True

    def test_description_is_nullable(self) -> None:
        """description 列应为可空。"""
        col = KnowledgeLinkEntity.__table__.columns["description"]
        assert col.nullable is True

    def test_no_deleted_at_column(self) -> None:
        """知识关联不使用软删除。"""
        column_names = {c.name for c in KnowledgeLinkEntity.__table__.columns}
        assert "deleted_at" not in column_names
