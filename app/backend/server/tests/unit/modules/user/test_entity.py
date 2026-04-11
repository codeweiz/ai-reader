"""UserEntity 实体定义测试。"""

from app.modules.user.entity import UserEntity


class TestUserEntity:
    """验证 UserEntity 的表定义和字段配置。"""

    def test_tablename_is_users(self) -> None:
        """表名应为 users。"""
        assert UserEntity.__tablename__ == "users"

    def test_has_required_columns(self) -> None:
        """应包含所有必需列。"""
        column_names = {c.name for c in UserEntity.__table__.columns}
        expected = {"id", "email", "hashed_password", "nickname", "avatar_url",
                    "subscription_tier", "created_at", "updated_at"}
        assert expected.issubset(column_names)

    def test_email_is_unique(self) -> None:
        """email 列应有唯一约束。"""
        email_col = UserEntity.__table__.columns["email"]
        assert email_col.unique is True

    def test_email_is_indexed(self) -> None:
        """email 列应有索引。"""
        email_col = UserEntity.__table__.columns["email"]
        assert email_col.index is True

    def test_subscription_tier_defaults_to_free(self) -> None:
        """subscription_tier 默认值应为 free。"""
        col = UserEntity.__table__.columns["subscription_tier"]
        assert col.server_default.arg == "free"
