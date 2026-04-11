"""用户模块服务层，编排注册、登录、用户信息和画像管理。"""

import logging
from uuid import UUID

from app.common.auth import create_access_token, hash_password, verify_password
from app.common.service import ServiceMixin
from app.core.exceptions import AuthenticationError, ValidationError
from app.modules.user.models import (
    User,
    UserCreate,
    UserProfile,
    UserProfileUpdate,
    UserUpdate,
    UserWithPassword,
)
from app.modules.user.repository import UserProfileRepository, UserRepository

logger = logging.getLogger(__name__)


class UserService(ServiceMixin):
    """用户服务，提供注册、登录、用户信息管理和画像管理。"""

    def __init__(
        self,
        user_repo: UserRepository,
        profile_repo: UserProfileRepository,
    ) -> None:
        self._user_repo = user_repo
        self._profile_repo = profile_repo

    @staticmethod
    def _to_user(user_with_password: UserWithPassword) -> User:
        """将含密码的用户模型脱敏为不含密码的 User 模型。

        Args:
            user_with_password: 含密码哈希的用户模型

        Returns:
            脱敏后的用户模型
        """
        return User.model_validate(
            user_with_password.model_dump(exclude={"hashed_password"}),
        )

    async def register(self, data: UserCreate) -> User:
        """注册新用户。

        Args:
            data: 用户注册数据（邮箱、密码、昵称）

        Returns:
            注册成功的用户（脱敏）

        Raises:
            ValidationError: 邮箱已被注册
        """
        existing = await self._user_repo.get_by_email(data.email)
        if existing is not None:
            raise ValidationError("该邮箱已注册")

        hashed = hash_password(data.password)
        user_with_pwd = await self._user_repo.create(
            data,
            hashed_password=hashed,
        )
        logger.info("用户注册成功: %s", user_with_pwd.id)
        return self._to_user(user_with_pwd)

    async def login(self, email: str, password: str) -> tuple[User, str]:
        """用户登录，验证凭据并签发访问令牌。

        Args:
            email: 用户邮箱
            password: 明文密码

        Returns:
            (脱敏用户, JWT 访问令牌)

        Raises:
            AuthenticationError: 邮箱不存在或密码不匹配
        """
        user_with_pwd = await self._user_repo.get_by_email(email)
        if user_with_pwd is None:
            raise AuthenticationError("邮箱或密码错误")

        if not verify_password(password, user_with_pwd.hashed_password):
            raise AuthenticationError("邮箱或密码错误")

        token = create_access_token(user_with_pwd.id)
        logger.info("用户登录成功: %s", user_with_pwd.id)
        return self._to_user(user_with_pwd), token

    async def get_user(self, user_id: UUID) -> User:
        """获取用户信息。

        Args:
            user_id: 用户 UUID

        Returns:
            脱敏用户模型

        Raises:
            NotFoundError: 用户不存在
        """
        user_with_pwd = self._get_or_raise(
            await self._user_repo.get_by_id(user_id),
            message="用户不存在",
        )
        return self._to_user(user_with_pwd)

    async def update_user(self, user_id: UUID, data: UserUpdate) -> User:
        """更新用户信息（昵称、头像等）。

        Args:
            user_id: 用户 UUID
            data: 更新数据

        Returns:
            更新后的脱敏用户模型

        Raises:
            NotFoundError: 用户不存在
        """
        user_with_pwd = self._get_or_raise(
            await self._user_repo.update(user_id, data),
            message="用户不存在",
        )
        return self._to_user(user_with_pwd)

    async def get_profile(self, user_id: UUID) -> UserProfile:
        """获取用户画像。

        Args:
            user_id: 用户 UUID

        Returns:
            用户画像模型

        Raises:
            NotFoundError: 画像不存在
        """
        profile = self._get_or_raise(
            await self._profile_repo.get_by_user_id(user_id),
            message="用户画像不存在",
        )
        return profile

    async def update_profile(
        self,
        user_id: UUID,
        data: UserProfileUpdate,
    ) -> UserProfile:
        """更新或创建用户画像。

        画像不存在时自动创建，存在时部分更新。

        Args:
            user_id: 用户 UUID
            data: 画像更新数据

        Returns:
            更新/创建后的画像模型
        """
        return await self._profile_repo.upsert(user_id, data)
