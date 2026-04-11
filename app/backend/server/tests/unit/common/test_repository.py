"""通用仓储层测试，使用真实数据库和 BookEntity 验证所有仓储操作。"""

import uuid
from datetime import datetime, timezone

import pytest
from sqlalchemy.ext.asyncio import AsyncSession

from app.common.repository import (
    BaseRepository,
    OwnedRepositoryMixin,
    SoftDeleteRepository,
    UpdatableRepository,
)
from app.common.schemas import AppModel
from app.core.exceptions import AuthorizationError
from app.modules.book.entity import BookEntity
from tests.helpers import make_entity_dict, make_uuid


# -- 测试用领域模型 --


class BookModel(AppModel):
    """测试用书籍领域模型。"""

    id: uuid.UUID
    title: str
    author: str | None = None
    format: str = "epub"
    total_chapters: int = 0
    file_size: int = 0
    ai_index_status: str = "pending"
    owner_id: uuid.UUID
    created_at: datetime
    updated_at: datetime
    deleted_at: datetime | None = None


class BookCreate(AppModel):
    """测试用书籍创建 DTO。"""

    title: str
    author: str | None = None
    format: str = "epub"
    total_chapters: int = 0
    file_size: int = 0


class BookUpdate(AppModel):
    """测试用书籍更新 DTO。"""

    title: str | None = None
    author: str | None = None


# -- 测试用仓储实现 --


class _TestBaseRepo(BaseRepository[BookEntity, BookModel, BookCreate]):
    """基础仓储的测试实现。"""

    entity_class = BookEntity
    model_class = BookModel


class _TestUpdatableRepo(
    UpdatableRepository[BookEntity, BookModel, BookCreate, BookUpdate],
):
    """可更新仓储的测试实现。"""

    entity_class = BookEntity
    model_class = BookModel


class _TestSoftDeleteRepo(
    SoftDeleteRepository[BookEntity, BookModel, BookCreate, BookUpdate],
):
    """软删除仓储的测试实现。"""

    entity_class = BookEntity
    model_class = BookModel


class _TestOwnedRepo(
    SoftDeleteRepository[BookEntity, BookModel, BookCreate, BookUpdate],
    OwnedRepositoryMixin[BookEntity, BookModel],
):
    """带所有权的软删除仓储测试实现。"""

    entity_class = BookEntity
    model_class = BookModel
    owner_field = "owner_id"


# -- 辅助函数 --


async def _insert_book(
    session: AsyncSession,
    **overrides: object,
) -> BookEntity:
    """向数据库插入一条测试书籍记录。"""
    fields = make_entity_dict(**overrides)
    entity = BookEntity(**fields)
    session.add(entity)
    await session.flush()
    return entity


# -- BaseRepository 测试 --


class TestBaseRepository:
    """验证 BaseRepository 的 CRUD 和分页行为。"""

    async def test_create_returns_model(self, async_session: AsyncSession) -> None:
        """create 应返回领域模型。"""
        repo = _TestBaseRepo(async_session)
        owner_id = make_uuid()
        data = BookCreate(title="创建测试", format="epub")
        result = await repo.create(data, owner_id=owner_id)

        assert isinstance(result, BookModel)
        assert result.title == "创建测试"
        assert result.owner_id == owner_id

    async def test_get_by_id_existing(self, async_session: AsyncSession) -> None:
        """get_by_id 应返回已存在的实体。"""
        entity = await _insert_book(async_session, title="存在的书")
        repo = _TestBaseRepo(async_session)
        result = await repo.get_by_id(entity.id)

        assert result is not None
        assert result.id == entity.id
        assert result.title == "存在的书"

    async def test_get_by_id_nonexistent(self, async_session: AsyncSession) -> None:
        """get_by_id 查询不存在的 ID 应返回 None。"""
        repo = _TestBaseRepo(async_session)
        result = await repo.get_by_id(make_uuid())
        assert result is None

    async def test_exists_returns_true_for_existing(
        self,
        async_session: AsyncSession,
    ) -> None:
        """exists 对已存在的实体应返回 True。"""
        entity = await _insert_book(async_session)
        repo = _TestBaseRepo(async_session)
        assert await repo.exists(entity.id) is True

    async def test_exists_returns_false_for_nonexistent(
        self,
        async_session: AsyncSession,
    ) -> None:
        """exists 对不存在的 ID 应返回 False。"""
        repo = _TestBaseRepo(async_session)
        assert await repo.exists(make_uuid()) is False

    async def test_list_returns_items_and_has_more(
        self,
        async_session: AsyncSession,
    ) -> None:
        """list 应返回数据列表和 has_more 标志。"""
        owner = make_uuid()
        for i in range(3):
            await _insert_book(async_session, title=f"列表书籍{i}", owner_id=owner)

        repo = _TestBaseRepo(async_session)
        items, has_more = await repo.list(limit=2)

        assert len(items) == 2
        assert has_more is True

    async def test_list_no_more_data(self, async_session: AsyncSession) -> None:
        """数据不足 limit 时 has_more 应为 False。"""
        await _insert_book(async_session, title="唯一书籍")
        repo = _TestBaseRepo(async_session)
        items, has_more = await repo.list(limit=10)

        assert len(items) >= 1
        assert has_more is False

    async def test_list_cursor_pagination(self, async_session: AsyncSession) -> None:
        """使用 before 游标应返回游标之前的记录。"""
        owner = make_uuid()
        books = []
        for i in range(4):
            b = await _insert_book(
                async_session,
                title=f"分页书籍{i}",
                owner_id=owner,
            )
            books.append(b)

        repo = _TestBaseRepo(async_session)
        # 先获取第一页
        first_page, _ = await repo.list(limit=2)
        # 用第一页最后一条作为游标
        cursor_id = first_page[-1].id
        second_page, _ = await repo.list(before=cursor_id, limit=10)

        # 第二页的记录应早于游标记录
        cursor_created = first_page[-1].created_at
        for item in second_page:
            assert item.created_at < cursor_created

    async def test_list_ordered_by_created_at_desc(
        self,
        async_session: AsyncSession,
    ) -> None:
        """list 默认按 created_at 降序排列。"""
        owner = make_uuid()
        for i in range(3):
            await _insert_book(async_session, title=f"排序{i}", owner_id=owner)

        repo = _TestBaseRepo(async_session)
        items, _ = await repo.list(limit=100)

        for i in range(len(items) - 1):
            assert items[i].created_at >= items[i + 1].created_at


# -- UpdatableRepository 测试 --


class TestUpdatableRepository:
    """验证 UpdatableRepository 的部分更新行为。"""

    async def test_update_partial_fields(self, async_session: AsyncSession) -> None:
        """update 应仅更新显式设置的字段。"""
        entity = await _insert_book(
            async_session,
            title="原标题",
            author="原作者",
        )
        repo = _TestUpdatableRepo(async_session)
        update_data = BookUpdate(title="新标题")
        result = await repo.update(entity.id, update_data)

        assert result is not None
        assert result.title == "新标题"
        assert result.author == "原作者"  # 未设置的字段保持不变

    async def test_update_nonexistent_returns_none(
        self,
        async_session: AsyncSession,
    ) -> None:
        """update 不存在的实体应返回 None。"""
        repo = _TestUpdatableRepo(async_session)
        result = await repo.update(make_uuid(), BookUpdate(title="无效"))
        assert result is None

    async def test_update_with_extra_fields(
        self,
        async_session: AsyncSession,
    ) -> None:
        """update 应支持通过 extra_fields 更新额外字段。"""
        entity = await _insert_book(async_session, title="原标题")
        repo = _TestUpdatableRepo(async_session)
        new_owner = make_uuid()
        result = await repo.update(
            entity.id,
            BookUpdate(title="新标题"),
            owner_id=new_owner,
        )

        assert result is not None
        assert result.title == "新标题"
        assert result.owner_id == new_owner


# -- SoftDeleteRepository 测试 --


class TestSoftDeleteRepository:
    """验证 SoftDeleteRepository 的软删除和过滤行为。"""

    async def test_base_query_excludes_deleted(
        self,
        async_session: AsyncSession,
    ) -> None:
        """_base_query 应自动排除已软删除的记录。"""
        entity = await _insert_book(async_session, title="将被删除")
        entity.deleted_at = datetime.now(timezone.utc)
        await async_session.flush()

        repo = _TestSoftDeleteRepo(async_session)
        result = await repo.get_by_id(entity.id)
        assert result is None

    async def test_soft_delete_sets_deleted_at(
        self,
        async_session: AsyncSession,
    ) -> None:
        """soft_delete 应设置 deleted_at 时间戳。"""
        entity = await _insert_book(async_session, title="待删除")
        repo = _TestSoftDeleteRepo(async_session)
        result = await repo.soft_delete(entity.id)

        assert result is True
        # 通过 get_by_id 确认已被过滤
        assert await repo.get_by_id(entity.id) is None

    async def test_soft_delete_nonexistent_returns_false(
        self,
        async_session: AsyncSession,
    ) -> None:
        """soft_delete 不存在的实体应返回 False。"""
        repo = _TestSoftDeleteRepo(async_session)
        result = await repo.soft_delete(make_uuid())
        assert result is False

    async def test_get_by_id_including_deleted(
        self,
        async_session: AsyncSession,
    ) -> None:
        """get_by_id_including_deleted 应能查到已软删除的记录。"""
        entity = await _insert_book(async_session, title="已删除但可查")
        repo = _TestSoftDeleteRepo(async_session)
        await repo.soft_delete(entity.id)

        result = await repo.get_by_id_including_deleted(entity.id)
        assert result is not None
        assert result.id == entity.id
        assert result.deleted_at is not None

    async def test_list_excludes_deleted(self, async_session: AsyncSession) -> None:
        """list 应排除已软删除的记录。"""
        owner = make_uuid()
        e1 = await _insert_book(async_session, title="活跃", owner_id=owner)
        e2 = await _insert_book(async_session, title="已删", owner_id=owner)

        repo = _TestSoftDeleteRepo(async_session)
        await repo.soft_delete(e2.id)

        items, _ = await repo.list(limit=100)
        ids = [item.id for item in items]
        assert e1.id in ids
        assert e2.id not in ids


# -- OwnedRepositoryMixin 测试 --


class TestOwnedRepositoryMixin:
    """验证 OwnedRepositoryMixin 的所有权过滤和校验行为。"""

    async def test_list_for_user_filters_by_owner(
        self,
        async_session: AsyncSession,
    ) -> None:
        """list_for_user 应仅返回指定用户的记录。"""
        user_a = make_uuid()
        user_b = make_uuid()
        await _insert_book(async_session, title="A的书", owner_id=user_a)
        await _insert_book(async_session, title="B的书", owner_id=user_b)

        repo = _TestOwnedRepo(async_session)
        items, _ = await repo.list_for_user(user_a, limit=100)

        assert all(item.owner_id == user_a for item in items)

    async def test_get_by_id_for_user_matching(
        self,
        async_session: AsyncSession,
    ) -> None:
        """get_by_id_for_user 应返回匹配用户的实体。"""
        user_id = make_uuid()
        entity = await _insert_book(async_session, title="我的书", owner_id=user_id)

        repo = _TestOwnedRepo(async_session)
        result = await repo.get_by_id_for_user(entity.id, user_id)
        assert result is not None
        assert result.id == entity.id

    async def test_get_by_id_for_user_not_matching(
        self,
        async_session: AsyncSession,
    ) -> None:
        """get_by_id_for_user 对不匹配的用户应返回 None。"""
        entity = await _insert_book(async_session, owner_id=make_uuid())

        repo = _TestOwnedRepo(async_session)
        result = await repo.get_by_id_for_user(entity.id, make_uuid())
        assert result is None

    async def test_soft_delete_for_user_success(
        self,
        async_session: AsyncSession,
    ) -> None:
        """soft_delete_for_user 对匹配的用户应成功删除。"""
        user_id = make_uuid()
        entity = await _insert_book(async_session, owner_id=user_id)

        repo = _TestOwnedRepo(async_session)
        result = await repo.soft_delete_for_user(entity.id, user_id)
        assert result is True
        assert await repo.get_by_id(entity.id) is None

    async def test_soft_delete_for_user_wrong_owner_raises(
        self,
        async_session: AsyncSession,
    ) -> None:
        """soft_delete_for_user 对不匹配的用户应抛出 AuthorizationError。"""
        entity = await _insert_book(async_session, owner_id=make_uuid())

        repo = _TestOwnedRepo(async_session)
        with pytest.raises(AuthorizationError):
            await repo.soft_delete_for_user(entity.id, make_uuid())

    async def test_soft_delete_for_user_nonexistent_returns_false(
        self,
        async_session: AsyncSession,
    ) -> None:
        """soft_delete_for_user 对不存在的实体应返回 False。"""
        repo = _TestOwnedRepo(async_session)
        result = await repo.soft_delete_for_user(make_uuid(), make_uuid())
        assert result is False

    async def test_list_for_user_cursor_pagination(
        self,
        async_session: AsyncSession,
    ) -> None:
        """list_for_user 应支持游标分页。"""
        user_id = make_uuid()
        for i in range(4):
            await _insert_book(
                async_session,
                title=f"用户分页{i}",
                owner_id=user_id,
            )

        repo = _TestOwnedRepo(async_session)
        first_page, has_more = await repo.list_for_user(user_id, limit=2)
        assert len(first_page) == 2
        assert has_more is True

        cursor_id = first_page[-1].id
        second_page, _ = await repo.list_for_user(
            user_id,
            before=cursor_id,
            limit=10,
        )
        # 确保第二页记录更早
        cursor_created = first_page[-1].created_at
        for item in second_page:
            assert item.created_at < cursor_created
