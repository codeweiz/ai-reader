"""ThemeCardEntity 实体定义测试。"""

from app.modules.knowledge.entity_theme_card import ThemeCardEntity


class TestThemeCardEntity:
    """验证 ThemeCardEntity 的表定义和字段配置。"""

    def test_tablename_is_theme_cards(self) -> None:
        """表名应为 theme_cards。"""
        assert ThemeCardEntity.__tablename__ == "theme_cards"

    def test_has_required_columns(self) -> None:
        """应包含所有必需列。"""
        column_names = {c.name for c in ThemeCardEntity.__table__.columns}
        expected = {
            "id", "user_id", "title", "description",
            "topic", "cover_image_url", "ai_summary", "item_count",
            "created_at", "updated_at",
        }
        assert expected.issubset(column_names)

    def test_user_id_is_indexed(self) -> None:
        """user_id 列应有索引。"""
        col = ThemeCardEntity.__table__.columns["user_id"]
        assert col.index is True

    def test_user_id_is_not_nullable(self) -> None:
        """user_id 列不可为空。"""
        col = ThemeCardEntity.__table__.columns["user_id"]
        assert col.nullable is False

    def test_title_is_not_nullable(self) -> None:
        """title 列不可为空。"""
        col = ThemeCardEntity.__table__.columns["title"]
        assert col.nullable is False

    def test_optional_fields_are_nullable(self) -> None:
        """可选字段应为可空。"""
        nullable_fields = [
            "description", "topic", "cover_image_url", "ai_summary",
        ]
        for field_name in nullable_fields:
            col = ThemeCardEntity.__table__.columns[field_name]
            assert col.nullable is True, f"{field_name} 应为可空"

    def test_no_deleted_at_column(self) -> None:
        """主题卡片不使用软删除。"""
        column_names = {c.name for c in ThemeCardEntity.__table__.columns}
        assert "deleted_at" not in column_names
