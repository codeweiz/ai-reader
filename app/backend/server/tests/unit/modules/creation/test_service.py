"""创作模块服务层测试，使用真实数据库验证 CreationService 的业务逻辑。"""

import uuid

import pytest
from sqlalchemy.ext.asyncio import AsyncSession

from app.core.exceptions import NotFoundError
from app.modules.creation.entity import CreationEntity
from app.modules.creation.entity_material import CreationMaterialEntity
from app.modules.creation.models import (
    CreationCreate,
    CreationMaterialCreate,
    CreationUpdate,
)
from app.modules.creation.repository import CreationMaterialRepository, CreationRepository
from app.modules.creation.service import CreationService
from tests.helpers import make_uuid

# -- 辅助函数 --


def _make_service(session: AsyncSession) -> CreationService:
    """创建 CreationService 实例。"""
    creation_repo = CreationRepository(session)
    material_repo = CreationMaterialRepository(session)
    return CreationService(creation_repo, material_repo)


async def _insert_creation(
    session: AsyncSession,
    *,
    user_id: uuid.UUID,
    title: str = "测试创作",
    status: str = "draft",
) -> CreationEntity:
    """直接向数据库插入创作实体。"""
    entity = CreationEntity(
        id=make_uuid(),
        user_id=user_id,
        title=title,
        status=status,
        word_count=0,
    )
    session.add(entity)
    await session.flush()
    return entity


async def _insert_material(
    session: AsyncSession,
    *,
    creation_id: uuid.UUID,
    sort_order: int = 0,
) -> CreationMaterialEntity:
    """直接向数据库插入素材实体。"""
    entity = CreationMaterialEntity(
        id=make_uuid(),
        creation_id=creation_id,
        source_type="note",
        source_id=make_uuid(),
        sort_order=sort_order,
    )
    session.add(entity)
    await session.flush()
    return entity


# -- 创作服务测试 --


class TestCreationServiceCreation:
    """验证 CreationService 的创作相关业务逻辑。"""

    async def test_create_creation(self, async_session: AsyncSession) -> None:
        """create_creation 应创建并返回创作。"""
        service = _make_service(async_session)
        user_id = make_uuid()
        data = CreationCreate(title="新创作", status="draft")

        result = await service.create_creation(user_id, data)

        assert result.title == "新创作"
        assert result.status == "draft"
        assert result.user_id == user_id

    async def test_get_creation_existing(self, async_session: AsyncSession) -> None:
        """get_creation 应返回存在的创作。"""
        user_id = make_uuid()
        entity = await _insert_creation(async_session, user_id=user_id)
        service = _make_service(async_session)

        result = await service.get_creation(user_id, entity.id)

        assert result.id == entity.id
        assert result.title == "测试创作"

    async def test_get_creation_not_found_raises(
        self,
        async_session: AsyncSession,
    ) -> None:
        """get_creation 查询不存在的创作应抛出 NotFoundError。"""
        service = _make_service(async_session)
        with pytest.raises(NotFoundError):
            await service.get_creation(make_uuid(), make_uuid())

    async def test_get_creation_wrong_user_raises(
        self,
        async_session: AsyncSession,
    ) -> None:
        """get_creation 查询他人的创作应抛出 NotFoundError。"""
        entity = await _insert_creation(async_session, user_id=make_uuid())
        service = _make_service(async_session)

        with pytest.raises(NotFoundError):
            await service.get_creation(make_uuid(), entity.id)

    async def test_list_creations(self, async_session: AsyncSession) -> None:
        """list_creations 应返回用户的创作列表。"""
        user_id = make_uuid()
        await _insert_creation(async_session, user_id=user_id, title="创作1")
        await _insert_creation(async_session, user_id=user_id, title="创作2")
        await _insert_creation(async_session, user_id=make_uuid(), title="他人")

        service = _make_service(async_session)
        items, _ = await service.list_creations(user_id, limit=100)

        assert len(items) == 2
        assert all(item.user_id == user_id for item in items)

    async def test_update_creation(self, async_session: AsyncSession) -> None:
        """update_creation 应更新创作字段。"""
        user_id = make_uuid()
        entity = await _insert_creation(
            async_session,
            user_id=user_id,
            title="原标题",
        )

        service = _make_service(async_session)
        result = await service.update_creation(
            user_id,
            entity.id,
            CreationUpdate(title="新标题"),
        )

        assert result.title == "新标题"

    async def test_update_creation_not_found_raises(
        self,
        async_session: AsyncSession,
    ) -> None:
        """update_creation 更新不存在的创作应抛出 NotFoundError。"""
        service = _make_service(async_session)
        with pytest.raises(NotFoundError):
            await service.update_creation(
                make_uuid(),
                make_uuid(),
                CreationUpdate(title="无效"),
            )

    async def test_update_creation_wrong_user_raises(
        self,
        async_session: AsyncSession,
    ) -> None:
        """update_creation 更新他人的创作应抛出 NotFoundError。"""
        entity = await _insert_creation(async_session, user_id=make_uuid())
        service = _make_service(async_session)

        with pytest.raises(NotFoundError):
            await service.update_creation(
                make_uuid(),
                entity.id,
                CreationUpdate(title="无权"),
            )

    async def test_delete_creation(self, async_session: AsyncSession) -> None:
        """delete_creation 应软删除创作。"""
        user_id = make_uuid()
        entity = await _insert_creation(async_session, user_id=user_id)

        service = _make_service(async_session)
        await service.delete_creation(user_id, entity.id)

        with pytest.raises(NotFoundError):
            await service.get_creation(user_id, entity.id)

    async def test_delete_creation_not_found_raises(
        self,
        async_session: AsyncSession,
    ) -> None:
        """delete_creation 删除不存在的创作应抛出 NotFoundError。"""
        service = _make_service(async_session)
        with pytest.raises(NotFoundError):
            await service.delete_creation(make_uuid(), make_uuid())


# -- 素材服务测试 --


class TestCreationServiceMaterial:
    """验证 CreationService 的素材相关业务逻辑。"""

    async def test_add_material(self, async_session: AsyncSession) -> None:
        """add_material 应创建并返回素材。"""
        user_id = make_uuid()
        creation = await _insert_creation(async_session, user_id=user_id)

        service = _make_service(async_session)
        data = CreationMaterialCreate(
            source_type="note",
            source_id=make_uuid(),
            excerpt="引用内容",
            sort_order=1,
        )
        result = await service.add_material(user_id, creation.id, data)

        assert result.source_type == "note"
        assert result.excerpt == "引用内容"
        assert result.sort_order == 1
        assert result.creation_id == creation.id

    async def test_add_material_creation_not_found_raises(
        self,
        async_session: AsyncSession,
    ) -> None:
        """add_material 向不存在的创作添加素材应抛出 NotFoundError。"""
        service = _make_service(async_session)
        with pytest.raises(NotFoundError):
            await service.add_material(
                make_uuid(),
                make_uuid(),
                CreationMaterialCreate(source_type="note", source_id=make_uuid()),
            )

    async def test_list_materials(self, async_session: AsyncSession) -> None:
        """list_materials 应返回创作的素材列表。"""
        user_id = make_uuid()
        creation = await _insert_creation(async_session, user_id=user_id)
        await _insert_material(async_session, creation_id=creation.id)
        await _insert_material(async_session, creation_id=creation.id)

        service = _make_service(async_session)
        items, _ = await service.list_materials(user_id, creation.id, limit=100)

        assert len(items) == 2
        assert all(item.creation_id == creation.id for item in items)

    async def test_list_materials_creation_not_found_raises(
        self,
        async_session: AsyncSession,
    ) -> None:
        """list_materials 查询不存在的创作素材应抛出 NotFoundError。"""
        service = _make_service(async_session)
        with pytest.raises(NotFoundError):
            await service.list_materials(make_uuid(), make_uuid(), limit=10)

    async def test_remove_material(self, async_session: AsyncSession) -> None:
        """remove_material 应移除素材。"""
        user_id = make_uuid()
        creation = await _insert_creation(async_session, user_id=user_id)
        mat = await _insert_material(async_session, creation_id=creation.id)

        service = _make_service(async_session)
        await service.remove_material(user_id, creation.id, mat.id)

        items, _ = await service.list_materials(user_id, creation.id, limit=100)
        assert not any(i.id == mat.id for i in items)

    async def test_remove_material_not_found_raises(
        self,
        async_session: AsyncSession,
    ) -> None:
        """remove_material 移除不存在的素材应抛出 NotFoundError。"""
        user_id = make_uuid()
        creation = await _insert_creation(async_session, user_id=user_id)

        service = _make_service(async_session)
        with pytest.raises(NotFoundError):
            await service.remove_material(user_id, creation.id, make_uuid())

    async def test_remove_material_creation_not_found_raises(
        self,
        async_session: AsyncSession,
    ) -> None:
        """remove_material 从不存在的创作移除素材应抛出 NotFoundError。"""
        service = _make_service(async_session)
        with pytest.raises(NotFoundError):
            await service.remove_material(make_uuid(), make_uuid(), make_uuid())
