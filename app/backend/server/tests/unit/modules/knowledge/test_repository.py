"""知识模块仓储层测试，验证 KnowledgeLinkRepository、ThemeCardRepository 和 ThemeCardItemRepository。"""

import uuid

from sqlalchemy.ext.asyncio import AsyncSession

from app.modules.knowledge.entity import KnowledgeLinkEntity
from app.modules.knowledge.entity_theme_card import ThemeCardEntity
from app.modules.knowledge.entity_theme_card_item import ThemeCardItemEntity
from app.modules.knowledge.models import (
    KnowledgeLink,
    KnowledgeLinkCreate,
    ThemeCard,
    ThemeCardCreate,
    ThemeCardItem,
    ThemeCardItemCreate,
    ThemeCardUpdate,
)
from app.modules.knowledge.repository import (
    KnowledgeLinkRepository,
    ThemeCardItemRepository,
    ThemeCardRepository,
)
from tests.helpers import make_uuid

# -- 辅助函数 --


async def _insert_link(
    session: AsyncSession,
    *,
    user_id: uuid.UUID | None = None,
    source_type: str = "note",
    target_type: str = "note",
    relationship_type: str = "similar",
    **kwargs: object,
) -> KnowledgeLinkEntity:
    """向数据库插入一条测试知识关联记录。"""
    entity = KnowledgeLinkEntity(
        id=kwargs.pop("id", make_uuid()),
        user_id=user_id or make_uuid(),
        source_type=source_type,
        source_id=kwargs.pop("source_id", make_uuid()),
        target_type=target_type,
        target_id=kwargs.pop("target_id", make_uuid()),
        relationship_type=relationship_type,
        **kwargs,
    )
    session.add(entity)
    await session.flush()
    return entity


async def _insert_card(
    session: AsyncSession,
    *,
    user_id: uuid.UUID | None = None,
    title: str = "测试主题卡片",
    **kwargs: object,
) -> ThemeCardEntity:
    """向数据库插入一条测试主题卡片记录。"""
    entity = ThemeCardEntity(
        id=kwargs.pop("id", make_uuid()),
        user_id=user_id or make_uuid(),
        title=title,
        item_count=kwargs.pop("item_count", 0),
        **kwargs,
    )
    session.add(entity)
    await session.flush()
    return entity


async def _insert_card_item(
    session: AsyncSession,
    *,
    theme_card_id: uuid.UUID,
    source_type: str = "note",
    sort_order: int = 0,
    **kwargs: object,
) -> ThemeCardItemEntity:
    """向数据库插入一条测试卡片条目记录。"""
    entity = ThemeCardItemEntity(
        id=kwargs.pop("id", make_uuid()),
        theme_card_id=theme_card_id,
        source_type=source_type,
        source_id=kwargs.pop("source_id", make_uuid()),
        sort_order=sort_order,
        **kwargs,
    )
    session.add(entity)
    await session.flush()
    return entity


# -- KnowledgeLinkRepository 测试 --


class TestKnowledgeLinkRepository:
    """验证 KnowledgeLinkRepository 的 CRUD、所有权过滤和按源查询行为。"""

    async def test_create_link_returns_model(
        self,
        async_session: AsyncSession,
    ) -> None:
        """create 应返回 KnowledgeLink 领域模型。"""
        repo = KnowledgeLinkRepository(async_session)
        user_id = make_uuid()
        data = KnowledgeLinkCreate(
            source_type="note",
            source_id=make_uuid(),
            target_type="book",
            target_id=make_uuid(),
            relationship_type="references",
            similarity_score=0.85,
        )
        result = await repo.create(data, user_id=user_id)

        assert isinstance(result, KnowledgeLink)
        assert result.source_type == "note"
        assert result.relationship_type == "references"
        assert result.similarity_score == 0.85
        assert result.user_id == user_id

    async def test_get_by_id_for_user_matching(
        self,
        async_session: AsyncSession,
    ) -> None:
        """get_by_id_for_user 应返回匹配用户的关联。"""
        user_id = make_uuid()
        entity = await _insert_link(async_session, user_id=user_id)

        repo = KnowledgeLinkRepository(async_session)
        result = await repo.get_by_id_for_user(entity.id, user_id)

        assert result is not None
        assert result.id == entity.id

    async def test_get_by_id_for_user_not_matching(
        self,
        async_session: AsyncSession,
    ) -> None:
        """get_by_id_for_user 对不匹配的用户应返回 None。"""
        entity = await _insert_link(async_session, user_id=make_uuid())

        repo = KnowledgeLinkRepository(async_session)
        result = await repo.get_by_id_for_user(entity.id, make_uuid())

        assert result is None

    async def test_list_for_user_returns_own_links(
        self,
        async_session: AsyncSession,
    ) -> None:
        """list_for_user 应仅返回当前用户的关联。"""
        user_a = make_uuid()
        user_b = make_uuid()
        await _insert_link(async_session, user_id=user_a)
        await _insert_link(async_session, user_id=user_b)

        repo = KnowledgeLinkRepository(async_session)
        items, _ = await repo.list_for_user(user_a, limit=100)

        assert all(item.user_id == user_a for item in items)

    async def test_list_for_user_pagination(
        self,
        async_session: AsyncSession,
    ) -> None:
        """list_for_user 应支持游标分页。"""
        user_id = make_uuid()
        for _ in range(4):
            await _insert_link(async_session, user_id=user_id)

        repo = KnowledgeLinkRepository(async_session)
        first_page, has_more = await repo.list_for_user(user_id, limit=2)
        assert len(first_page) == 2
        assert has_more is True

    async def test_list_by_source_filters_correctly(
        self,
        async_session: AsyncSession,
    ) -> None:
        """list_by_source 应仅返回指定源资源的关联。"""
        user_id = make_uuid()
        source_id = make_uuid()
        await _insert_link(
            async_session,
            user_id=user_id,
            source_type="note",
            source_id=source_id,
        )
        await _insert_link(
            async_session,
            user_id=user_id,
            source_type="note",
            source_id=make_uuid(),
        )

        repo = KnowledgeLinkRepository(async_session)
        items, _ = await repo.list_by_source(
            user_id,
            "note",
            source_id,
            limit=100,
        )

        assert len(items) == 1
        assert items[0].source_id == source_id

    async def test_delete_removes_link(
        self,
        async_session: AsyncSession,
    ) -> None:
        """delete 应硬删除关联。"""
        user_id = make_uuid()
        entity = await _insert_link(async_session, user_id=user_id)

        repo = KnowledgeLinkRepository(async_session)
        result = await repo.delete(entity.id)
        assert result is True

        found = await repo.get_by_id(entity.id)
        assert found is None

    async def test_delete_nonexistent_returns_false(
        self,
        async_session: AsyncSession,
    ) -> None:
        """delete 对不存在的关联应返回 False。"""
        repo = KnowledgeLinkRepository(async_session)
        result = await repo.delete(make_uuid())
        assert result is False


# -- ThemeCardRepository 测试 --


class TestThemeCardRepository:
    """验证 ThemeCardRepository 的 CRUD 和所有权过滤行为。"""

    async def test_create_card_returns_model(
        self,
        async_session: AsyncSession,
    ) -> None:
        """create 应返回 ThemeCard 领域模型。"""
        repo = ThemeCardRepository(async_session)
        user_id = make_uuid()
        data = ThemeCardCreate(
            title="测试卡片",
            description="描述",
            topic="技术",
        )
        result = await repo.create(data, user_id=user_id)

        assert isinstance(result, ThemeCard)
        assert result.title == "测试卡片"
        assert result.description == "描述"
        assert result.topic == "技术"
        assert result.user_id == user_id
        assert result.item_count == 0

    async def test_get_by_id_for_user_matching(
        self,
        async_session: AsyncSession,
    ) -> None:
        """get_by_id_for_user 应返回匹配用户的卡片。"""
        user_id = make_uuid()
        entity = await _insert_card(async_session, user_id=user_id)

        repo = ThemeCardRepository(async_session)
        result = await repo.get_by_id_for_user(entity.id, user_id)

        assert result is not None
        assert result.id == entity.id

    async def test_get_by_id_for_user_not_matching(
        self,
        async_session: AsyncSession,
    ) -> None:
        """get_by_id_for_user 对不匹配的用户应返回 None。"""
        entity = await _insert_card(async_session, user_id=make_uuid())

        repo = ThemeCardRepository(async_session)
        result = await repo.get_by_id_for_user(entity.id, make_uuid())

        assert result is None

    async def test_list_for_user_returns_own_cards(
        self,
        async_session: AsyncSession,
    ) -> None:
        """list_for_user 应仅返回当前用户的卡片。"""
        user_a = make_uuid()
        user_b = make_uuid()
        await _insert_card(async_session, user_id=user_a, title="A的卡片")
        await _insert_card(async_session, user_id=user_b, title="B的卡片")

        repo = ThemeCardRepository(async_session)
        items, _ = await repo.list_for_user(user_a, limit=100)

        assert all(item.user_id == user_a for item in items)
        assert any(item.title == "A的卡片" for item in items)

    async def test_list_for_user_pagination(
        self,
        async_session: AsyncSession,
    ) -> None:
        """list_for_user 应支持游标分页。"""
        user_id = make_uuid()
        for i in range(4):
            await _insert_card(
                async_session,
                user_id=user_id,
                title=f"分页卡片{i}",
            )

        repo = ThemeCardRepository(async_session)
        first_page, has_more = await repo.list_for_user(user_id, limit=2)
        assert len(first_page) == 2
        assert has_more is True

    async def test_update_card(
        self,
        async_session: AsyncSession,
    ) -> None:
        """update 应正确更新卡片字段。"""
        user_id = make_uuid()
        entity = await _insert_card(
            async_session,
            user_id=user_id,
            title="原标题",
        )

        repo = ThemeCardRepository(async_session)
        result = await repo.update(
            entity.id,
            ThemeCardUpdate(title="新标题", topic="更新主题"),
        )

        assert result is not None
        assert result.title == "新标题"
        assert result.topic == "更新主题"

    async def test_update_nonexistent_returns_none(
        self,
        async_session: AsyncSession,
    ) -> None:
        """update 对不存在的卡片应返回 None。"""
        repo = ThemeCardRepository(async_session)
        result = await repo.update(make_uuid(), ThemeCardUpdate(title="无效"))
        assert result is None


# -- ThemeCardItemRepository 测试 --


class TestThemeCardItemRepository:
    """验证 ThemeCardItemRepository 的创建、按卡片查询和删除行为。"""

    async def test_create_item_returns_model(
        self,
        async_session: AsyncSession,
    ) -> None:
        """create 应返回 ThemeCardItem 领域模型。"""
        card = await _insert_card(async_session)
        repo = ThemeCardItemRepository(async_session)
        data = ThemeCardItemCreate(
            source_type="note",
            source_id=make_uuid(),
            sort_order=1,
        )
        result = await repo.create(data, theme_card_id=card.id)

        assert isinstance(result, ThemeCardItem)
        assert result.source_type == "note"
        assert result.sort_order == 1
        assert result.theme_card_id == card.id

    async def test_list_by_card_returns_items(
        self,
        async_session: AsyncSession,
    ) -> None:
        """list_by_card 应返回指定卡片的条目。"""
        card_a = await _insert_card(async_session)
        card_b = await _insert_card(async_session)
        await _insert_card_item(async_session, theme_card_id=card_a.id)
        await _insert_card_item(async_session, theme_card_id=card_b.id)

        repo = ThemeCardItemRepository(async_session)
        items, _ = await repo.list_by_card(card_a.id, limit=100)

        assert all(item.theme_card_id == card_a.id for item in items)

    async def test_list_by_card_pagination(
        self,
        async_session: AsyncSession,
    ) -> None:
        """list_by_card 应支持游标分页。"""
        card = await _insert_card(async_session)
        for i in range(4):
            await _insert_card_item(
                async_session,
                theme_card_id=card.id,
                sort_order=i,
            )

        repo = ThemeCardItemRepository(async_session)
        first_page, has_more = await repo.list_by_card(card.id, limit=2)
        assert len(first_page) == 2
        assert has_more is True

    async def test_list_by_card_ordered_by_sort_order(
        self,
        async_session: AsyncSession,
    ) -> None:
        """list_by_card 应按 sort_order 升序排列。"""
        card = await _insert_card(async_session)
        await _insert_card_item(async_session, theme_card_id=card.id, sort_order=3)
        await _insert_card_item(async_session, theme_card_id=card.id, sort_order=1)
        await _insert_card_item(async_session, theme_card_id=card.id, sort_order=2)

        repo = ThemeCardItemRepository(async_session)
        items, _ = await repo.list_by_card(card.id, limit=100)

        assert [item.sort_order for item in items] == [1, 2, 3]

    async def test_list_by_card_empty(
        self,
        async_session: AsyncSession,
    ) -> None:
        """list_by_card 查询无条目的卡片应返回空列表。"""
        card = await _insert_card(async_session)

        repo = ThemeCardItemRepository(async_session)
        items, has_more = await repo.list_by_card(card.id, limit=10)

        assert items == []
        assert has_more is False

    async def test_delete_removes_item(
        self,
        async_session: AsyncSession,
    ) -> None:
        """delete 应硬删除条目。"""
        card = await _insert_card(async_session)
        item = await _insert_card_item(async_session, theme_card_id=card.id)

        repo = ThemeCardItemRepository(async_session)
        result = await repo.delete(item.id)
        assert result is True

        items, _ = await repo.list_by_card(card.id, limit=100)
        assert not any(i.id == item.id for i in items)

    async def test_delete_nonexistent_returns_false(
        self,
        async_session: AsyncSession,
    ) -> None:
        """delete 对不存在的条目应返回 False。"""
        repo = ThemeCardItemRepository(async_session)
        result = await repo.delete(make_uuid())
        assert result is False
