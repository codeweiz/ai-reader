"""用户模块领域模型测试。"""

from datetime import datetime, timezone
from uuid import uuid4

from app.modules.user.models import (
    User,
    UserCreate,
    UserProfile,
    UserProfileUpdate,
    UserUpdate,
    UserWithPassword,
)


class TestUser:
    """验证 User 领域模型。"""

    def test_valid_user(self) -> None:
        """合法数据应成功创建 User 实例。"""
        now = datetime.now(tz=timezone.utc)
        user = User(
            id=uuid4(),
            email="test@example.com",
            nickname="读书人",
            avatar_url=None,
            created_at=now,
            updated_at=now,
        )
        assert user.email == "test@example.com"
        assert user.nickname == "读书人"
        assert user.avatar_url is None

    def test_no_password_field(self) -> None:
        """User 模型不应包含密码字段。"""
        assert "hashed_password" not in User.model_fields
        assert "password" not in User.model_fields

    def test_from_attributes_enabled(self) -> None:
        """应支持从 ORM 对象构造。"""
        assert User.model_config.get("from_attributes") is True


class TestUserWithPassword:
    """验证 UserWithPassword 领域模型。"""

    def test_has_hashed_password(self) -> None:
        """应包含 hashed_password 字段。"""
        assert "hashed_password" in UserWithPassword.model_fields

    def test_valid_user_with_password(self) -> None:
        """合法数据应成功创建 UserWithPassword 实例。"""
        now = datetime.now(tz=timezone.utc)
        user = UserWithPassword(
            id=uuid4(),
            email="test@example.com",
            hashed_password="$2b$12$hash",
            nickname=None,
            avatar_url=None,
            created_at=now,
            updated_at=now,
        )
        assert user.hashed_password == "$2b$12$hash"


class TestUserCreate:
    """验证 UserCreate 领域模型。"""

    def test_valid_create(self) -> None:
        """合法数据应成功创建。"""
        data = UserCreate(email="test@example.com", password="secure123")
        assert data.email == "test@example.com"
        assert data.password == "secure123"
        assert data.nickname is None

    def test_with_nickname(self) -> None:
        """带昵称的创建应正确赋值。"""
        data = UserCreate(
            email="test@example.com",
            password="secure123",
            nickname="小明",
        )
        assert data.nickname == "小明"


class TestUserUpdate:
    """验证 UserUpdate 领域模型。"""

    def test_default_none(self) -> None:
        """所有字段默认应为 None。"""
        data = UserUpdate()
        assert data.nickname is None
        assert data.avatar_url is None

    def test_partial_update(self) -> None:
        """应支持只设置部分字段。"""
        data = UserUpdate(nickname="新昵称")
        assert data.nickname == "新昵称"
        assert data.avatar_url is None

    def test_exclude_unset(self) -> None:
        """exclude_unset 应正确过滤未设置的字段。"""
        data = UserUpdate(nickname="新昵称")
        dumped = data.model_dump(exclude_unset=True)
        assert dumped == {"nickname": "新昵称"}


class TestUserProfile:
    """验证 UserProfile 领域模型。"""

    def test_valid_profile(self) -> None:
        """合法数据应成功创建 UserProfile 实例。"""
        now = datetime.now(tz=timezone.utc)
        profile = UserProfile(
            id=uuid4(),
            user_id=uuid4(),
            reading_preference="科幻",
            cognitive_level="高级",
            english_level="中级",
            interests="编程,哲学",
            personality_traits=None,
            ai_summary=None,
            created_at=now,
            updated_at=now,
        )
        assert profile.reading_preference == "科幻"
        assert profile.cognitive_level == "高级"

    def test_all_optional_fields(self) -> None:
        """画像字段应全部可选（AI 渐进式填充）。"""
        now = datetime.now(tz=timezone.utc)
        profile = UserProfile(
            id=uuid4(),
            user_id=uuid4(),
            reading_preference=None,
            cognitive_level=None,
            english_level=None,
            interests=None,
            personality_traits=None,
            ai_summary=None,
            created_at=now,
            updated_at=now,
        )
        assert profile.reading_preference is None


class TestUserProfileUpdate:
    """验证 UserProfileUpdate 领域模型。"""

    def test_default_none(self) -> None:
        """所有字段默认应为 None。"""
        data = UserProfileUpdate()
        assert data.reading_preference is None
        assert data.cognitive_level is None

    def test_exclude_unset(self) -> None:
        """exclude_unset 应正确过滤未设置的字段。"""
        data = UserProfileUpdate(reading_preference="历史")
        dumped = data.model_dump(exclude_unset=True)
        assert dumped == {"reading_preference": "历史"}
