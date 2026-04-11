"""用户模块 Schema 验证测试。"""

from datetime import datetime, timezone
from uuid import uuid4

from app.modules.user.schemas import UserCreateRequest, UserLoginRequest, UserResponse


class TestUserCreateRequest:
    """验证用户创建请求 Schema。"""

    def test_valid_request(self) -> None:
        """合法请求应通过验证。"""
        req = UserCreateRequest(email="test@example.com", password="secure123")
        assert req.email == "test@example.com"
        assert req.password == "secure123"

    def test_optional_nickname(self) -> None:
        """nickname 应为可选字段，默认 None。"""
        req = UserCreateRequest(email="test@example.com", password="secure123")
        assert req.nickname is None

    def test_with_nickname(self) -> None:
        """提供 nickname 时应正确赋值。"""
        req = UserCreateRequest(
            email="test@example.com",
            password="secure123",
            nickname="读书人",
        )
        assert req.nickname == "读书人"


class TestUserLoginRequest:
    """验证用户登录请求 Schema。"""

    def test_valid_request(self) -> None:
        """合法登录请求应通过验证。"""
        req = UserLoginRequest(email="test@example.com", password="secure123")
        assert req.email == "test@example.com"


class TestUserResponse:
    """验证用户响应 Schema。"""

    def test_valid_response(self) -> None:
        """合法响应应通过验证。"""
        now = datetime.now(tz=timezone.utc)
        resp = UserResponse(
            id=uuid4(),
            email="test@example.com",
            nickname="读书人",
            avatar_url=None,
            created_at=now,
            updated_at=now,
        )
        assert resp.email == "test@example.com"

    def test_no_subscription_tier_field(self) -> None:
        """UserResponse 不应包含 subscription_tier 字段。"""
        assert "subscription_tier" not in UserResponse.model_fields

    def test_from_attributes_enabled(self) -> None:
        """应支持从 ORM 对象构造。"""
        assert UserResponse.model_config.get("from_attributes") is True
