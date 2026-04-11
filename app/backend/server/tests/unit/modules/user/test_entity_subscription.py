"""SubscriptionEntity 实体定义测试。"""

from app.modules.user.entity_subscription import SubscriptionEntity


class TestSubscriptionEntity:
    """验证 SubscriptionEntity 的表定义和字段配置。"""

    def test_tablename_is_subscriptions(self) -> None:
        """表名应为 subscriptions。"""
        assert SubscriptionEntity.__tablename__ == "subscriptions"

    def test_has_required_columns(self) -> None:
        """应包含所有必需列。"""
        column_names = {c.name for c in SubscriptionEntity.__table__.columns}
        expected = {
            "id", "user_id", "tier", "status",
            "started_at", "expires_at",
            "created_at", "updated_at",
        }
        assert expected.issubset(column_names)

    def test_user_id_is_indexed(self) -> None:
        """user_id 列应有索引。"""
        col = SubscriptionEntity.__table__.columns["user_id"]
        assert col.index is True

    def test_user_id_is_not_nullable(self) -> None:
        """user_id 列不可为空。"""
        col = SubscriptionEntity.__table__.columns["user_id"]
        assert col.nullable is False

    def test_tier_is_not_nullable(self) -> None:
        """tier 列不可为空。"""
        col = SubscriptionEntity.__table__.columns["tier"]
        assert col.nullable is False

    def test_status_is_not_nullable(self) -> None:
        """status 列不可为空。"""
        col = SubscriptionEntity.__table__.columns["status"]
        assert col.nullable is False

    def test_started_at_is_not_nullable(self) -> None:
        """started_at 列不可为空。"""
        col = SubscriptionEntity.__table__.columns["started_at"]
        assert col.nullable is False

    def test_expires_at_is_nullable(self) -> None:
        """expires_at 列应为可空（终身订阅无过期时间）。"""
        col = SubscriptionEntity.__table__.columns["expires_at"]
        assert col.nullable is True
