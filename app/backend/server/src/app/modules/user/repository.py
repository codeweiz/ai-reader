"""用户模块仓储层，提供用户和画像的数据持久化操作。"""

import logging
from typing import Any
from uuid import UUID

from sqlalchemy import select

from app.common.repository import UpdatableRepository
from app.modules.user.entity import UserEntity
from app.modules.user.entity_profile import UserProfileEntity
from app.modules.user.models import (
    UserCreate,
    UserProfile,
    UserProfileUpdate,
    UserUpdate,
    UserWithPassword,
)

logger = logging.getLogger(__name__)


class UserRepository(
    UpdatableRepository[UserEntity, UserWithPassword, UserCreate, UserUpdate],
):
    """用户仓储，提供按邮箱查询和密码哈希处理。

    model_class 为 UserWithPassword，service 层负责脱敏转换。
    """

    entity_class = UserEntity
    model_class = UserWithPassword

    async def get_by_email(self, email: str) -> UserWithPassword | None:
        """按邮箱查询用户。

        Args:
            email: 用户邮箱

        Returns:
            对应的用户模型（含密码），不存在时返回 None
        """
        stmt = self._base_query().where(self.entity_class.email == email)
        result = await self._session.execute(stmt)
        entity = result.scalar_one_or_none()
        return self._to_model(entity) if entity else None

    async def create(self, data: UserCreate, **extra_fields: Any) -> UserWithPassword:
        """创建新用户。

        UserCreate 含 password 明文字段，但 UserEntity 需要 hashed_password。
        调用方需通过 extra_fields 传入 hashed_password。

        Args:
            data: 用户创建数据（含明文 password）
            **extra_fields: 额外字段，必须包含 hashed_password

        Returns:
            创建后的用户模型（含密码哈希）
        """
        fields = data.model_dump(exclude={"password"})
        fields.update(extra_fields)
        entity = self.entity_class(**fields)
        self._session.add(entity)
        await self._session.flush()
        return self._to_model(entity)


class UserProfileRepository(
    UpdatableRepository[
        UserProfileEntity,
        UserProfile,
        UserProfileUpdate,
        UserProfileUpdate,
    ],
):
    """用户画像仓储，提供按 user_id 查询和 upsert 能力。"""

    entity_class = UserProfileEntity
    model_class = UserProfile

    async def get_by_user_id(self, user_id: UUID) -> UserProfile | None:
        """按用户 ID 查询画像（一对一关系）。

        Args:
            user_id: 用户 UUID

        Returns:
            对应的画像模型，不存在时返回 None
        """
        stmt = self._base_query().where(self.entity_class.user_id == user_id)
        result = await self._session.execute(stmt)
        entity = result.scalar_one_or_none()
        return self._to_model(entity) if entity else None

    async def upsert(self, user_id: UUID, data: UserProfileUpdate) -> UserProfile:
        """更新或创建用户画像。

        画像存在则部分更新，不存在则创建新记录。

        Args:
            user_id: 用户 UUID
            data: 画像更新数据

        Returns:
            更新/创建后的画像模型
        """
        stmt = select(self.entity_class).where(
            self.entity_class.user_id == user_id,
        )
        result = await self._session.execute(stmt)
        entity = result.scalar_one_or_none()

        if entity is not None:
            update_fields = data.model_dump(exclude_unset=True)
            for key, value in update_fields.items():
                setattr(entity, key, value)
            await self._session.flush()
            await self._session.refresh(entity)
            return self._to_model(entity)

        # 不存在则创建
        fields = data.model_dump(exclude_unset=True)
        fields["user_id"] = user_id
        entity = self.entity_class(**fields)
        self._session.add(entity)
        await self._session.flush()
        return self._to_model(entity)
