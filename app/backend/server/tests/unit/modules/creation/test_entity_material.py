"""CreationMaterialEntity 实体定义测试。"""

from app.modules.creation.entity_material import CreationMaterialEntity


class TestCreationMaterialEntity:
    """验证 CreationMaterialEntity 的表定义和字段配置。"""

    def test_tablename_is_creation_materials(self) -> None:
        """表名应为 creation_materials。"""
        assert CreationMaterialEntity.__tablename__ == "creation_materials"

    def test_has_required_columns(self) -> None:
        """应包含所有必需列。"""
        column_names = {c.name for c in CreationMaterialEntity.__table__.columns}
        expected = {
            "id", "creation_id", "source_type", "source_id",
            "excerpt", "sort_order",
            "created_at", "updated_at",
        }
        assert expected.issubset(column_names)

    def test_creation_id_is_indexed(self) -> None:
        """creation_id 列应有索引。"""
        col = CreationMaterialEntity.__table__.columns["creation_id"]
        assert col.index is True

    def test_creation_id_is_not_nullable(self) -> None:
        """creation_id 列不可为空。"""
        col = CreationMaterialEntity.__table__.columns["creation_id"]
        assert col.nullable is False

    def test_source_type_is_not_nullable(self) -> None:
        """source_type 列不可为空。"""
        col = CreationMaterialEntity.__table__.columns["source_type"]
        assert col.nullable is False

    def test_source_id_is_not_nullable(self) -> None:
        """source_id 列不可为空。"""
        col = CreationMaterialEntity.__table__.columns["source_id"]
        assert col.nullable is False

    def test_excerpt_is_nullable(self) -> None:
        """excerpt 列应为可空。"""
        col = CreationMaterialEntity.__table__.columns["excerpt"]
        assert col.nullable is True

    def test_no_deleted_at_column(self) -> None:
        """创作素材不使用软删除。"""
        column_names = {c.name for c in CreationMaterialEntity.__table__.columns}
        assert "deleted_at" not in column_names
