"""UserProfileEntity 实体定义测试。"""

from app.modules.user.entity_profile import UserProfileEntity


class TestUserProfileEntity:
    """验证 UserProfileEntity 的表定义和字段配置。"""

    def test_tablename_is_user_profiles(self) -> None:
        """表名应为 user_profiles。"""
        assert UserProfileEntity.__tablename__ == "user_profiles"

    def test_has_required_columns(self) -> None:
        """应包含所有必需列。"""
        column_names = {c.name for c in UserProfileEntity.__table__.columns}
        expected = {
            "id", "user_id", "reading_preference", "cognitive_level",
            "english_level", "interests", "personality_traits", "ai_summary",
            "created_at", "updated_at",
        }
        assert expected.issubset(column_names)

    def test_user_id_is_unique(self) -> None:
        """user_id 列应有唯一约束（一个用户只有一份画像）。"""
        col = UserProfileEntity.__table__.columns["user_id"]
        assert col.unique is True

    def test_user_id_is_indexed(self) -> None:
        """user_id 列应有索引。"""
        col = UserProfileEntity.__table__.columns["user_id"]
        assert col.index is True

    def test_user_id_is_not_nullable(self) -> None:
        """user_id 列不可为空。"""
        col = UserProfileEntity.__table__.columns["user_id"]
        assert col.nullable is False

    def test_optional_fields_are_nullable(self) -> None:
        """画像字段应为可空（AI 渐进式填充）。"""
        nullable_fields = [
            "reading_preference", "cognitive_level", "english_level",
            "interests", "personality_traits", "ai_summary",
        ]
        for field_name in nullable_fields:
            col = UserProfileEntity.__table__.columns[field_name]
            assert col.nullable is True, f"{field_name} 应为可空"
