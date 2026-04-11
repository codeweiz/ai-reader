"""认证与授权工具测试：密码哈希、JWT 令牌、请求头解析。"""

import pytest

from app.common.auth import (
    create_access_token,
    decode_access_token,
    get_current_user_id,
    hash_password,
    verify_password,
)
from app.core.config import Settings
from app.core.exceptions import AuthenticationError
from tests.helpers import make_uuid


def _make_settings(**overrides: object) -> Settings:
    """创建测试用配置实例。"""
    defaults = {
        "SECRET_KEY": "test-secret-key-for-unit-tests",
        "ACCESS_TOKEN_EXPIRE_MINUTES": 30,
    }
    defaults.update(overrides)
    return Settings(**defaults)


class TestPasswordHashing:
    """验证密码哈希和验证往返正确性。"""

    def test_hash_password_produces_hash(self) -> None:
        """hash_password 应生成与原始密码不同的哈希字符串。"""
        plain = "test_password_123"
        hashed = hash_password(plain)
        assert hashed != plain
        assert len(hashed) > 0

    def test_verify_password_correct(self) -> None:
        """正确密码应通过验证。"""
        plain = "my_secure_password"
        hashed = hash_password(plain)
        assert verify_password(plain, hashed) is True

    def test_verify_password_incorrect(self) -> None:
        """错误密码不应通过验证。"""
        hashed = hash_password("correct_password")
        assert verify_password("wrong_password", hashed) is False

    def test_hash_produces_different_hashes_for_same_input(self) -> None:
        """bcrypt 每次哈希结果应不同（盐值不同）。"""
        plain = "same_password"
        h1 = hash_password(plain)
        h2 = hash_password(plain)
        assert h1 != h2
        # 但两个哈希都应能验证通过
        assert verify_password(plain, h1) is True
        assert verify_password(plain, h2) is True


class TestJWTToken:
    """验证 JWT 令牌的创建和解码往返正确性。"""

    def test_create_and_decode_roundtrip(self) -> None:
        """创建的令牌应能被正确解码还原用户 ID。"""
        settings = _make_settings()
        uid = make_uuid()
        token = create_access_token(uid, settings=settings)
        decoded = decode_access_token(token, settings=settings)
        assert decoded == uid

    def test_decode_with_wrong_secret_raises(self) -> None:
        """使用错误的密钥解码应抛出 AuthenticationError。"""
        uid = make_uuid()
        token = create_access_token(uid, settings=_make_settings(SECRET_KEY="key-a"))

        with pytest.raises(AuthenticationError):
            decode_access_token(token, settings=_make_settings(SECRET_KEY="key-b"))

    def test_decode_expired_token_raises(self) -> None:
        """过期令牌应抛出 AuthenticationError。"""
        settings = _make_settings(ACCESS_TOKEN_EXPIRE_MINUTES=-1)
        uid = make_uuid()
        token = create_access_token(uid, settings=settings)

        with pytest.raises(AuthenticationError):
            decode_access_token(token, settings=settings)

    def test_decode_malformed_token_raises(self) -> None:
        """格式错误的令牌应抛出 AuthenticationError。"""
        settings = _make_settings()
        with pytest.raises(AuthenticationError):
            decode_access_token("not-a-valid-jwt", settings=settings)

    def test_decode_token_without_sub_raises(self) -> None:
        """缺少 sub 字段的令牌应抛出 AuthenticationError。"""
        from jose import jwt

        settings = _make_settings()
        token = jwt.encode({"foo": "bar"}, settings.SECRET_KEY, algorithm="HS256")
        with pytest.raises(AuthenticationError) as exc_info:
            decode_access_token(token, settings=settings)
        assert "缺少用户标识" in exc_info.value.message

    def test_decode_token_with_invalid_uuid_sub_raises(self) -> None:
        """sub 字段不是有效 UUID 时应抛出 AuthenticationError。"""
        from jose import jwt

        settings = _make_settings()
        token = jwt.encode(
            {"sub": "not-a-uuid"},
            settings.SECRET_KEY,
            algorithm="HS256",
        )
        with pytest.raises(AuthenticationError) as exc_info:
            decode_access_token(token, settings=settings)
        assert "格式错误" in exc_info.value.message


class TestGetCurrentUserId:
    """验证请求头解析逻辑。"""

    def test_valid_bearer_token(self) -> None:
        """有效的 Bearer token 应返回用户 ID。"""
        # get_current_user_id 内部使用 get_settings()，因此必须用相同 settings 创建 token
        from app.core.config import get_settings

        settings = get_settings()
        uid = make_uuid()
        token = create_access_token(uid, settings=settings)
        header = f"Bearer {token}"
        result = get_current_user_id(authorization=header)
        assert result == uid

    def test_missing_bearer_prefix_raises(self) -> None:
        """缺少 Bearer 前缀应抛出 AuthenticationError。"""
        with pytest.raises(AuthenticationError) as exc_info:
            get_current_user_id(authorization="Token abc123")
        assert "格式错误" in exc_info.value.message

    def test_empty_token_raises(self) -> None:
        """Bearer 后无令牌内容应抛出 AuthenticationError。"""
        with pytest.raises(AuthenticationError):
            get_current_user_id(authorization="Bearer ")
