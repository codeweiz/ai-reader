"""用户模块仓储层测试（真实数据库）。"""

import pytest
from sqlalchemy.ext.asyncio import AsyncSession

from app.common.auth import hash_password
from app.modules.user.models import (
    UserCreate,
    UserProfileUpdate,
    UserUpdate,
)
from app.modules.user.repository import UserProfileRepository, UserRepository


class TestUserRepository:
    """验证 UserRepository 的数据持久化操作。"""

    async def test_create_user(self, async_session: AsyncSession) -> None:
        """应成功创建用户并返回含密码的模型。"""
        repo = UserRepository(async_session)
        data = UserCreate(email="create@test.com", password="pass123")
        hashed = hash_password("pass123")

        user = await repo.create(data, hashed_password=hashed)

        assert user.email == "create@test.com"
        assert user.hashed_password == hashed
        assert user.id is not None
        assert user.nickname is None

    async def test_create_user_with_nickname(
        self,
        async_session: AsyncSession,
    ) -> None:
        """带昵称创建用户应正确赋值。"""
        repo = UserRepository(async_session)
        data = UserCreate(
            email="nick@test.com",
            password="pass123",
            nickname="读者",
        )
        hashed = hash_password("pass123")

        user = await repo.create(data, hashed_password=hashed)

        assert user.nickname == "读者"

    async def test_get_by_id(self, async_session: AsyncSession) -> None:
        """应按 ID 正确查询用户。"""
        repo = UserRepository(async_session)
        data = UserCreate(email="getid@test.com", password="pass123")
        hashed = hash_password("pass123")
        created = await repo.create(data, hashed_password=hashed)

        found = await repo.get_by_id(created.id)

        assert found is not None
        assert found.id == created.id
        assert found.email == "getid@test.com"

    async def test_get_by_id_not_found(
        self,
        async_session: AsyncSession,
    ) -> None:
        """查询不存在的 ID 应返回 None。"""
        from uuid import uuid4

        repo = UserRepository(async_session)
        found = await repo.get_by_id(uuid4())

        assert found is None

    async def test_get_by_email(self, async_session: AsyncSession) -> None:
        """应按邮箱正确查询用户。"""
        repo = UserRepository(async_session)
        data = UserCreate(email="byemail@test.com", password="pass123")
        hashed = hash_password("pass123")
        await repo.create(data, hashed_password=hashed)

        found = await repo.get_by_email("byemail@test.com")

        assert found is not None
        assert found.email == "byemail@test.com"
        assert found.hashed_password == hashed

    async def test_get_by_email_not_found(
        self,
        async_session: AsyncSession,
    ) -> None:
        """查询不存在的邮箱应返回 None。"""
        repo = UserRepository(async_session)
        found = await repo.get_by_email("nonexistent@test.com")

        assert found is None

    async def test_update_user(self, async_session: AsyncSession) -> None:
        """应成功更新用户字段。"""
        repo = UserRepository(async_session)
        data = UserCreate(email="update@test.com", password="pass123")
        hashed = hash_password("pass123")
        created = await repo.create(data, hashed_password=hashed)

        update_data = UserUpdate(nickname="新昵称")
        updated = await repo.update(created.id, update_data)

        assert updated is not None
        assert updated.nickname == "新昵称"
        assert updated.email == "update@test.com"

    async def test_update_user_partial(
        self,
        async_session: AsyncSession,
    ) -> None:
        """部分更新不应影响未设置的字段。"""
        repo = UserRepository(async_session)
        data = UserCreate(
            email="partial@test.com",
            password="pass123",
            nickname="原昵称",
        )
        hashed = hash_password("pass123")
        created = await repo.create(data, hashed_password=hashed)

        update_data = UserUpdate(avatar_url="https://example.com/avatar.jpg")
        updated = await repo.update(created.id, update_data)

        assert updated is not None
        assert updated.nickname == "原昵称"
        assert updated.avatar_url == "https://example.com/avatar.jpg"

    async def test_update_nonexistent_user(
        self,
        async_session: AsyncSession,
    ) -> None:
        """更新不存在的用户应返回 None。"""
        from uuid import uuid4

        repo = UserRepository(async_session)
        update_data = UserUpdate(nickname="不存在")
        updated = await repo.update(uuid4(), update_data)

        assert updated is None


class TestUserProfileRepository:
    """验证 UserProfileRepository 的数据持久化操作。"""

    async def _create_user(self, session: AsyncSession) -> "UserWithPassword":
        """辅助方法：在数据库中创建一个用户。"""
        from app.modules.user.models import UserWithPassword

        repo = UserRepository(session)
        data = UserCreate(email=f"profile-{id(session)}@test.com", password="p")
        hashed = hash_password("p")
        return await repo.create(data, hashed_password=hashed)

    async def test_get_by_user_id_not_found(
        self,
        async_session: AsyncSession,
    ) -> None:
        """查询不存在画像的用户应返回 None。"""
        from uuid import uuid4

        repo = UserProfileRepository(async_session)
        profile = await repo.get_by_user_id(uuid4())

        assert profile is None

    async def test_upsert_create(self, async_session: AsyncSession) -> None:
        """upsert 不存在的画像应创建新记录。"""
        user = await self._create_user(async_session)
        repo = UserProfileRepository(async_session)

        data = UserProfileUpdate(reading_preference="科幻", english_level="中级")
        profile = await repo.upsert(user.id, data)

        assert profile is not None
        assert profile.user_id == user.id
        assert profile.reading_preference == "科幻"
        assert profile.english_level == "中级"
        assert profile.cognitive_level is None

    async def test_upsert_update(self, async_session: AsyncSession) -> None:
        """upsert 已存在的画像应更新字段。"""
        user = await self._create_user(async_session)
        repo = UserProfileRepository(async_session)

        # 先创建
        create_data = UserProfileUpdate(reading_preference="科幻")
        await repo.upsert(user.id, create_data)

        # 再更新
        update_data = UserProfileUpdate(
            reading_preference="历史",
            cognitive_level="高级",
        )
        profile = await repo.upsert(user.id, update_data)

        assert profile.reading_preference == "历史"
        assert profile.cognitive_level == "高级"

    async def test_get_by_user_id_after_upsert(
        self,
        async_session: AsyncSession,
    ) -> None:
        """upsert 创建的画像应能通过 get_by_user_id 查询到。"""
        user = await self._create_user(async_session)
        repo = UserProfileRepository(async_session)

        data = UserProfileUpdate(interests="编程,哲学")
        created = await repo.upsert(user.id, data)

        found = await repo.get_by_user_id(user.id)

        assert found is not None
        assert found.id == created.id
        assert found.interests == "编程,哲学"
