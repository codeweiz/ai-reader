"""用户模块服务层测试（真实数据库）。"""

import pytest
from sqlalchemy.ext.asyncio import AsyncSession

from app.core.exceptions import AuthenticationError, NotFoundError, ValidationError
from app.modules.user.models import (
    UserCreate,
    UserProfileUpdate,
    UserUpdate,
)
from app.modules.user.repository import UserProfileRepository, UserRepository
from app.modules.user.service import UserService


def _make_service(session: AsyncSession) -> UserService:
    """辅助方法：构造 UserService 实例。"""
    user_repo = UserRepository(session)
    profile_repo = UserProfileRepository(session)
    return UserService(user_repo, profile_repo)


class TestRegister:
    """验证用户注册流程。"""

    async def test_register_success(self, async_session: AsyncSession) -> None:
        """注册新用户应成功返回脱敏 User。"""
        service = _make_service(async_session)
        data = UserCreate(email="reg@test.com", password="secure123")

        user = await service.register(data)

        assert user.email == "reg@test.com"
        assert user.id is not None
        assert not hasattr(user, "hashed_password") or "hashed_password" not in user.model_fields

    async def test_register_with_nickname(
        self,
        async_session: AsyncSession,
    ) -> None:
        """带昵称注册应正确赋值。"""
        service = _make_service(async_session)
        data = UserCreate(
            email="regnick@test.com",
            password="secure123",
            nickname="爱读书",
        )

        user = await service.register(data)

        assert user.nickname == "爱读书"

    async def test_register_duplicate_email(
        self,
        async_session: AsyncSession,
    ) -> None:
        """重复邮箱注册应抛出 ValidationError。"""
        service = _make_service(async_session)
        data = UserCreate(email="dup@test.com", password="secure123")
        await service.register(data)

        with pytest.raises(ValidationError, match="该邮箱已注册"):
            await service.register(data)

    async def test_register_returns_user_without_password(
        self,
        async_session: AsyncSession,
    ) -> None:
        """注册返回的 User 不应包含密码哈希。"""
        from app.modules.user.models import User

        service = _make_service(async_session)
        data = UserCreate(email="nopwd@test.com", password="secure123")

        user = await service.register(data)

        # User 模型类不含 hashed_password 字段
        assert isinstance(user, User)
        assert "hashed_password" not in User.model_fields


class TestLogin:
    """验证用户登录流程。"""

    async def test_login_success(self, async_session: AsyncSession) -> None:
        """正确凭据应返回用户和令牌。"""
        service = _make_service(async_session)
        await service.register(
            UserCreate(email="login@test.com", password="secure123"),
        )

        user, token = await service.login("login@test.com", "secure123")

        assert user.email == "login@test.com"
        assert isinstance(token, str)
        assert len(token) > 0

    async def test_login_wrong_email(
        self,
        async_session: AsyncSession,
    ) -> None:
        """不存在的邮箱应抛出 AuthenticationError。"""
        service = _make_service(async_session)

        with pytest.raises(AuthenticationError, match="邮箱或密码错误"):
            await service.login("nobody@test.com", "secure123")

    async def test_login_wrong_password(
        self,
        async_session: AsyncSession,
    ) -> None:
        """密码错误应抛出 AuthenticationError。"""
        service = _make_service(async_session)
        await service.register(
            UserCreate(email="wrongpwd@test.com", password="secure123"),
        )

        with pytest.raises(AuthenticationError, match="邮箱或密码错误"):
            await service.login("wrongpwd@test.com", "wrongpass")

    async def test_login_error_does_not_reveal_which_field(
        self,
        async_session: AsyncSession,
    ) -> None:
        """错误邮箱和错误密码的错误消息应相同，不泄露具体原因。"""
        service = _make_service(async_session)
        await service.register(
            UserCreate(email="reveal@test.com", password="secure123"),
        )

        with pytest.raises(AuthenticationError) as exc_wrong_email:
            await service.login("wrong@test.com", "secure123")

        with pytest.raises(AuthenticationError) as exc_wrong_pwd:
            await service.login("reveal@test.com", "wrongpass")

        assert exc_wrong_email.value.message == exc_wrong_pwd.value.message


class TestGetUser:
    """验证获取用户信息。"""

    async def test_get_existing_user(
        self,
        async_session: AsyncSession,
    ) -> None:
        """应返回脱敏的用户信息。"""
        service = _make_service(async_session)
        created = await service.register(
            UserCreate(email="getuser@test.com", password="secure123"),
        )

        user = await service.get_user(created.id)

        assert user.id == created.id
        assert user.email == "getuser@test.com"

    async def test_get_nonexistent_user(
        self,
        async_session: AsyncSession,
    ) -> None:
        """查询不存在的用户应抛出 NotFoundError。"""
        from uuid import uuid4

        service = _make_service(async_session)

        with pytest.raises(NotFoundError, match="用户不存在"):
            await service.get_user(uuid4())


class TestUpdateUser:
    """验证用户信息更新。"""

    async def test_update_nickname(self, async_session: AsyncSession) -> None:
        """应成功更新昵称。"""
        service = _make_service(async_session)
        created = await service.register(
            UserCreate(email="upnick@test.com", password="secure123"),
        )

        updated = await service.update_user(
            created.id,
            UserUpdate(nickname="新名字"),
        )

        assert updated.nickname == "新名字"
        assert updated.email == "upnick@test.com"

    async def test_update_avatar(self, async_session: AsyncSession) -> None:
        """应成功更新头像 URL。"""
        service = _make_service(async_session)
        created = await service.register(
            UserCreate(email="upavatar@test.com", password="secure123"),
        )

        updated = await service.update_user(
            created.id,
            UserUpdate(avatar_url="https://example.com/new.jpg"),
        )

        assert updated.avatar_url == "https://example.com/new.jpg"

    async def test_update_nonexistent_user(
        self,
        async_session: AsyncSession,
    ) -> None:
        """更新不存在的用户应抛出 NotFoundError。"""
        from uuid import uuid4

        service = _make_service(async_session)

        with pytest.raises(NotFoundError, match="用户不存在"):
            await service.update_user(uuid4(), UserUpdate(nickname="不存在"))


class TestGetProfile:
    """验证获取用户画像。"""

    async def test_get_nonexistent_profile(
        self,
        async_session: AsyncSession,
    ) -> None:
        """用户没有画像时应抛出 NotFoundError。"""
        service = _make_service(async_session)
        user = await service.register(
            UserCreate(email="noprofile@test.com", password="secure123"),
        )

        with pytest.raises(NotFoundError, match="用户画像不存在"):
            await service.get_profile(user.id)

    async def test_get_existing_profile(
        self,
        async_session: AsyncSession,
    ) -> None:
        """已创建画像应能正常获取。"""
        service = _make_service(async_session)
        user = await service.register(
            UserCreate(email="hasprof@test.com", password="secure123"),
        )
        await service.update_profile(
            user.id,
            UserProfileUpdate(reading_preference="科幻"),
        )

        profile = await service.get_profile(user.id)

        assert profile.user_id == user.id
        assert profile.reading_preference == "科幻"


class TestUpdateProfile:
    """验证用户画像更新。"""

    async def test_create_profile_via_upsert(
        self,
        async_session: AsyncSession,
    ) -> None:
        """画像不存在时 update_profile 应自动创建。"""
        service = _make_service(async_session)
        user = await service.register(
            UserCreate(email="createprof@test.com", password="secure123"),
        )

        profile = await service.update_profile(
            user.id,
            UserProfileUpdate(english_level="高级"),
        )

        assert profile.user_id == user.id
        assert profile.english_level == "高级"

    async def test_update_existing_profile(
        self,
        async_session: AsyncSession,
    ) -> None:
        """画像已存在时应正确更新。"""
        service = _make_service(async_session)
        user = await service.register(
            UserCreate(email="updprof@test.com", password="secure123"),
        )
        await service.update_profile(
            user.id,
            UserProfileUpdate(reading_preference="科幻"),
        )

        profile = await service.update_profile(
            user.id,
            UserProfileUpdate(
                reading_preference="历史",
                cognitive_level="中级",
            ),
        )

        assert profile.reading_preference == "历史"
        assert profile.cognitive_level == "中级"
