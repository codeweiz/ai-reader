"""创作模块仓储层测试，验证 CreationRepository 和 CreationMaterialRepository。"""

import uuid

import pytest
from sqlalchemy.ext.asyncio import AsyncSession

from app.core.exceptions import AuthorizationError
from app.modules.creation.entity import CreationEntity
from app.modules.creation.entity_material import CreationMaterialEntity
from app.modules.creation.models import (
    Creation,
    CreationCreate,
    CreationMaterial,
    CreationMaterialCreate,
    CreationUpdate,
)
from app.modules.creation.repository import CreationMaterialRepository, CreationRepository
from tests.helpers import make_uuid

# -- 辅助函数 --


async def _insert_creation(
    session: AsyncSession,
    *,
    user_id: uuid.UUID | None = None,
    title: str = "测试创作",
    status: str = "draft",
    **kwargs: object,
) -> CreationEntity:
    """向数据库插入一条测试创作记录。"""
    entity = CreationEntity(
        id=kwargs.pop("id", make_uuid()),
        user_id=user_id or make_uuid(),
        title=title,
        status=status,
        word_count=kwargs.pop("word_count", 0),
        **kwargs,
    )
    session.add(entity)
    await session.flush()
    return entity


async def _insert_material(
    session: AsyncSession,
    *,
    creation_id: uuid.UUID,
    source_type: str = "note",
    sort_order: int = 0,
    **kwargs: object,
) -> CreationMaterialEntity:
    """向数据库插入一条测试素材记录。"""
    entity = CreationMaterialEntity(
        id=kwargs.pop("id", make_uuid()),
        creation_id=creation_id,
        source_type=source_type,
        source_id=kwargs.pop("source_id", make_uuid()),
        sort_order=sort_order,
        **kwargs,
    )
    session.add(entity)
    await session.flush()
    return entity


# -- CreationRepository 测试 --


class TestCreationRepository:
    """验证 CreationRepository 的 CRUD、软删除和所有权过滤行为。"""

    async def test_create_creation_returns_model(
        self,
        async_session: AsyncSession,
    ) -> None:
        """create 应返回 Creation 领域模型。"""
        repo = CreationRepository(async_session)
        user_id = make_uuid()
        data = CreationCreate(title="新创作", status="draft")
        result = await repo.create(data, user_id=user_id)

        assert isinstance(result, Creation)
        assert result.title == "新创作"
        assert result.status == "draft"
        assert result.user_id == user_id
        assert result.word_count == 0

    async def test_get_by_id_for_user_matching(
        self,
        async_session: AsyncSession,
    ) -> None:
        """get_by_id_for_user 应返回匹配用户的创作。"""
        user_id = make_uuid()
        entity = await _insert_creation(async_session, user_id=user_id)

        repo = CreationRepository(async_session)
        result = await repo.get_by_id_for_user(entity.id, user_id)

        assert result is not None
        assert result.id == entity.id

    async def test_get_by_id_for_user_not_matching(
        self,
        async_session: AsyncSession,
    ) -> None:
        """get_by_id_for_user 对不匹配的用户应返回 None。"""
        entity = await _insert_creation(async_session, user_id=make_uuid())

        repo = CreationRepository(async_session)
        result = await repo.get_by_id_for_user(entity.id, make_uuid())

        assert result is None

    async def test_list_for_user_returns_own_creations(
        self,
        async_session: AsyncSession,
    ) -> None:
        """list_for_user 应仅返回当前用户的创作。"""
        user_a = make_uuid()
        user_b = make_uuid()
        await _insert_creation(async_session, user_id=user_a, title="A的创作")
        await _insert_creation(async_session, user_id=user_b, title="B的创作")

        repo = CreationRepository(async_session)
        items, _ = await repo.list_for_user(user_a, limit=100)

        assert all(item.user_id == user_a for item in items)
        assert any(item.title == "A的创作" for item in items)

    async def test_list_for_user_pagination(
        self,
        async_session: AsyncSession,
    ) -> None:
        """list_for_user 应支持游标分页。"""
        user_id = make_uuid()
        for i in range(4):
            await _insert_creation(
                async_session,
                user_id=user_id,
                title=f"分页创作{i}",
            )

        repo = CreationRepository(async_session)
        first_page, has_more = await repo.list_for_user(user_id, limit=2)
        assert len(first_page) == 2
        assert has_more is True

    async def test_update_creation(
        self,
        async_session: AsyncSession,
    ) -> None:
        """update 应正确更新创作字段。"""
        user_id = make_uuid()
        entity = await _insert_creation(
            async_session,
            user_id=user_id,
            title="原标题",
        )

        repo = CreationRepository(async_session)
        result = await repo.update(
            entity.id,
            CreationUpdate(title="新标题", status="published"),
        )

        assert result is not None
        assert result.title == "新标题"
        assert result.status == "published"

    async def test_update_nonexistent_returns_none(
        self,
        async_session: AsyncSession,
    ) -> None:
        """update 对不存在的创作应返回 None。"""
        repo = CreationRepository(async_session)
        result = await repo.update(make_uuid(), CreationUpdate(title="无效"))
        assert result is None

    async def test_soft_delete_excludes_from_list(
        self,
        async_session: AsyncSession,
    ) -> None:
        """soft_delete 后的创作不应出现在列表中。"""
        user_id = make_uuid()
        e1 = await _insert_creation(
            async_session,
            user_id=user_id,
            title="保留",
        )
        e2 = await _insert_creation(
            async_session,
            user_id=user_id,
            title="删除",
        )

        repo = CreationRepository(async_session)
        await repo.soft_delete(e2.id)

        items, _ = await repo.list_for_user(user_id, limit=100)
        ids = [item.id for item in items]
        assert e1.id in ids
        assert e2.id not in ids

    async def test_soft_delete_for_user_owner(
        self,
        async_session: AsyncSession,
    ) -> None:
        """soft_delete_for_user 所有者应能成功删除。"""
        user_id = make_uuid()
        entity = await _insert_creation(async_session, user_id=user_id)

        repo = CreationRepository(async_session)
        result = await repo.soft_delete_for_user(entity.id, user_id)
        assert result is True

    async def test_soft_delete_for_user_wrong_user_raises(
        self,
        async_session: AsyncSession,
    ) -> None:
        """soft_delete_for_user 非所有者应抛出 AuthorizationError。"""
        entity = await _insert_creation(async_session, user_id=make_uuid())

        repo = CreationRepository(async_session)
        with pytest.raises(AuthorizationError):
            await repo.soft_delete_for_user(entity.id, make_uuid())

    async def test_soft_delete_for_user_nonexistent_returns_false(
        self,
        async_session: AsyncSession,
    ) -> None:
        """soft_delete_for_user 对不存在的创作应返回 False。"""
        repo = CreationRepository(async_session)
        result = await repo.soft_delete_for_user(make_uuid(), make_uuid())
        assert result is False


# -- CreationMaterialRepository 测试 --


class TestCreationMaterialRepository:
    """验证 CreationMaterialRepository 的创建、按创作查询和删除行为。"""

    async def test_create_material_returns_model(
        self,
        async_session: AsyncSession,
    ) -> None:
        """create 应返回 CreationMaterial 领域模型。"""
        creation = await _insert_creation(async_session)
        repo = CreationMaterialRepository(async_session)
        data = CreationMaterialCreate(
            source_type="note",
            source_id=make_uuid(),
            excerpt="引用文本",
            sort_order=1,
        )
        result = await repo.create(data, creation_id=creation.id)

        assert isinstance(result, CreationMaterial)
        assert result.source_type == "note"
        assert result.excerpt == "引用文本"
        assert result.sort_order == 1
        assert result.creation_id == creation.id

    async def test_list_by_creation_returns_materials(
        self,
        async_session: AsyncSession,
    ) -> None:
        """list_by_creation 应返回指定创作的素材。"""
        creation_a = await _insert_creation(async_session)
        creation_b = await _insert_creation(async_session)
        await _insert_material(async_session, creation_id=creation_a.id)
        await _insert_material(async_session, creation_id=creation_b.id)

        repo = CreationMaterialRepository(async_session)
        items, _ = await repo.list_by_creation(creation_a.id, limit=100)

        assert all(item.creation_id == creation_a.id for item in items)

    async def test_list_by_creation_pagination(
        self,
        async_session: AsyncSession,
    ) -> None:
        """list_by_creation 应支持游标分页。"""
        creation = await _insert_creation(async_session)
        for i in range(4):
            await _insert_material(
                async_session,
                creation_id=creation.id,
                sort_order=i,
            )

        repo = CreationMaterialRepository(async_session)
        first_page, has_more = await repo.list_by_creation(creation.id, limit=2)
        assert len(first_page) == 2
        assert has_more is True

    async def test_list_by_creation_ordered_by_sort_order(
        self,
        async_session: AsyncSession,
    ) -> None:
        """list_by_creation 应按 sort_order 升序排列。"""
        creation = await _insert_creation(async_session)
        await _insert_material(async_session, creation_id=creation.id, sort_order=3)
        await _insert_material(async_session, creation_id=creation.id, sort_order=1)
        await _insert_material(async_session, creation_id=creation.id, sort_order=2)

        repo = CreationMaterialRepository(async_session)
        items, _ = await repo.list_by_creation(creation.id, limit=100)

        assert [item.sort_order for item in items] == [1, 2, 3]

    async def test_list_by_creation_empty(
        self,
        async_session: AsyncSession,
    ) -> None:
        """list_by_creation 查询无素材的创作应返回空列表。"""
        creation = await _insert_creation(async_session)

        repo = CreationMaterialRepository(async_session)
        items, has_more = await repo.list_by_creation(creation.id, limit=10)

        assert items == []
        assert has_more is False

    async def test_delete_removes_material(
        self,
        async_session: AsyncSession,
    ) -> None:
        """delete 应硬删除素材。"""
        creation = await _insert_creation(async_session)
        mat = await _insert_material(async_session, creation_id=creation.id)

        repo = CreationMaterialRepository(async_session)
        result = await repo.delete(mat.id)
        assert result is True

        items, _ = await repo.list_by_creation(creation.id, limit=100)
        assert not any(i.id == mat.id for i in items)

    async def test_delete_nonexistent_returns_false(
        self,
        async_session: AsyncSession,
    ) -> None:
        """delete 对不存在的素材应返回 False。"""
        repo = CreationMaterialRepository(async_session)
        result = await repo.delete(make_uuid())
        assert result is False
