"""ThemeCardItemEntity 实体定义测试。"""

from app.modules.knowledge.entity_theme_card_item import ThemeCardItemEntity


class TestThemeCardItemEntity:
    """验证 ThemeCardItemEntity 的表定义和字段配置。"""

    def test_tablename_is_theme_card_items(self) -> None:
        """表名应为 theme_card_items。"""
        assert ThemeCardItemEntity.__tablename__ == "theme_card_items"

    def test_has_required_columns(self) -> None:
        """应包含所有必需列。"""
        column_names = {c.name for c in ThemeCardItemEntity.__table__.columns}
        expected = {
            "id", "theme_card_id", "source_type", "source_id",
            "sort_order", "created_at",
        }
        assert expected.issubset(column_names)

    def test_theme_card_id_is_indexed(self) -> None:
        """theme_card_id 列应有索引。"""
        col = ThemeCardItemEntity.__table__.columns["theme_card_id"]
        assert col.index is True

    def test_theme_card_id_is_not_nullable(self) -> None:
        """theme_card_id 列不可为空。"""
        col = ThemeCardItemEntity.__table__.columns["theme_card_id"]
        assert col.nullable is False

    def test_source_type_is_not_nullable(self) -> None:
        """source_type 列不可为空。"""
        col = ThemeCardItemEntity.__table__.columns["source_type"]
        assert col.nullable is False

    def test_source_id_is_not_nullable(self) -> None:
        """source_id 列不可为空。"""
        col = ThemeCardItemEntity.__table__.columns["source_id"]
        assert col.nullable is False

    def test_no_updated_at_column(self) -> None:
        """条目不使用 TimestampMixin，不应有 updated_at 列。"""
        column_names = {c.name for c in ThemeCardItemEntity.__table__.columns}
        assert "updated_at" not in column_names

    def test_created_at_has_server_default(self) -> None:
        """created_at 应有服务端默认值。"""
        col = ThemeCardItemEntity.__table__.columns["created_at"]
        assert col.server_default is not None

    def test_created_at_is_not_nullable(self) -> None:
        """created_at 列不可为空。"""
        col = ThemeCardItemEntity.__table__.columns["created_at"]
        assert col.nullable is False
