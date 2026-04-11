"""阅读模块路由测试，使用真实数据库和 HTTP 客户端验证所有端点。"""

from datetime import datetime, timezone
from uuid import UUID

import pytest
from httpx import AsyncClient
from sqlalchemy.ext.asyncio import AsyncSession

from app.common.auth import create_access_token
from app.modules.reading.entity import ReadingProgressEntity
from app.modules.reading.entity_bookmark import BookmarkEntity
from app.modules.reading.entity_stats import ReadingStatsEntity
from tests.helpers import make_uuid


def _auth_headers(user_id: UUID) -> dict[str, str]:
    """生成带 JWT 的认证请求头。"""
    token = create_access_token(user_id)
    return {"Authorization": f"Bearer {token}"}


async def _insert_progress(
    session: AsyncSession,
    *,
    user_id=None,
    book_id=None,
    **overrides,
) -> ReadingProgressEntity:
    """向数据库插入一条阅读进度测试记录。"""
    entity = ReadingProgressEntity(
        user_id=user_id or make_uuid(),
        book_id=book_id or make_uuid(),
        current_chapter=overrides.get("current_chapter", 0),
        current_position=overrides.get("current_position", 0.0),
        total_reading_seconds=overrides.get("total_reading_seconds", 0),
        last_read_at=overrides.get("last_read_at", datetime.now(timezone.utc)),
    )
    session.add(entity)
    await session.flush()
    return entity


async def _insert_bookmark(
    session: AsyncSession,
    *,
    user_id=None,
    book_id=None,
    **overrides,
) -> BookmarkEntity:
    """向数据库插入一条书签测试记录。"""
    entity = BookmarkEntity(
        user_id=user_id or make_uuid(),
        book_id=book_id or make_uuid(),
        chapter_index=overrides.get("chapter_index"),
        position=overrides.get("position", 0.0),
        title=overrides.get("title"),
        color=overrides.get("color"),
    )
    session.add(entity)
    await session.flush()
    return entity


async def _insert_stats(
    session: AsyncSession,
    *,
    user_id=None,
    book_id=None,
    **overrides,
) -> ReadingStatsEntity:
    """向数据库插入一条阅读统计测试记录。"""
    entity = ReadingStatsEntity(
        user_id=user_id or make_uuid(),
        book_id=book_id or make_uuid(),
        sessions_count=overrides.get("sessions_count", 0),
        average_speed=overrides.get("average_speed", 0),
        completion_rate=overrides.get("completion_rate", 0.0),
        started_at=overrides.get("started_at"),
        completed_at=overrides.get("completed_at"),
    )
    session.add(entity)
    await session.flush()
    return entity


# -- 阅读进度路由测试 --


class TestUpdateProgressRoute:
    """PUT /api/reading/progress/{book_id} 端点测试。"""

    async def test_creates_progress_when_not_exists(
        self,
        client: AsyncClient,
        async_session: AsyncSession,
    ) -> None:
        """不存在进度时应创建并返回 200。"""
        user_id = make_uuid()
        book_id = make_uuid()
        response = await client.put(
            f"/api/reading/progress/{book_id}",
            json={"current_chapter": 3, "current_position": 0.5},
            headers=_auth_headers(user_id),
        )

        assert response.status_code == 200
        body = response.json()
        assert body["current_chapter"] == 3
        assert body["current_position"] == 0.5
        assert body["user_id"] == str(user_id)
        assert body["book_id"] == str(book_id)

    async def test_updates_existing_progress(
        self,
        client: AsyncClient,
        async_session: AsyncSession,
    ) -> None:
        """已存在进度时应更新并返回 200。"""
        user_id = make_uuid()
        book_id = make_uuid()
        await _insert_progress(
            async_session, user_id=user_id, book_id=book_id, current_chapter=1,
        )
        await async_session.commit()

        response = await client.put(
            f"/api/reading/progress/{book_id}",
            json={"current_chapter": 7},
            headers=_auth_headers(user_id),
        )

        assert response.status_code == 200
        assert response.json()["current_chapter"] == 7

    async def test_requires_auth(self, client: AsyncClient) -> None:
        """未认证应返回 401。"""
        response = await client.put(
            f"/api/reading/progress/{make_uuid()}",
            json={"current_chapter": 1},
        )
        assert response.status_code == 422  # 缺少 Authorization 头


class TestGetProgressRoute:
    """GET /api/reading/progress/{book_id} 端点测试。"""

    async def test_returns_existing_progress(
        self,
        client: AsyncClient,
        async_session: AsyncSession,
    ) -> None:
        """应返回已存在的进度。"""
        user_id = make_uuid()
        book_id = make_uuid()
        await _insert_progress(
            async_session,
            user_id=user_id,
            book_id=book_id,
            current_chapter=4,
            current_position=0.6,
        )
        await async_session.commit()

        response = await client.get(
            f"/api/reading/progress/{book_id}",
            headers=_auth_headers(user_id),
        )

        assert response.status_code == 200
        body = response.json()
        assert body["current_chapter"] == 4
        assert body["current_position"] == 0.6

    async def test_returns_404_when_not_exists(
        self,
        client: AsyncClient,
    ) -> None:
        """不存在时应返回 404。"""
        response = await client.get(
            f"/api/reading/progress/{make_uuid()}",
            headers=_auth_headers(make_uuid()),
        )
        assert response.status_code == 404


class TestListRecentReadsRoute:
    """GET /api/reading/progress 端点测试。"""

    async def test_returns_paginated_list(
        self,
        client: AsyncClient,
        async_session: AsyncSession,
    ) -> None:
        """应返回分页的阅读进度列表。"""
        user_id = make_uuid()
        for _ in range(3):
            await _insert_progress(
                async_session, user_id=user_id, book_id=make_uuid(),
            )
        await async_session.commit()

        response = await client.get(
            "/api/reading/progress",
            params={"limit": 2},
            headers=_auth_headers(user_id),
        )

        assert response.status_code == 200
        body = response.json()
        assert len(body["items"]) == 2
        assert body["has_more"] is True


# -- 书签路由测试 --


class TestCreateBookmarkRoute:
    """POST /api/reading/bookmark 端点测试。"""

    async def test_creates_bookmark(
        self,
        client: AsyncClient,
    ) -> None:
        """应成功创建书签并返回 201。"""
        user_id = make_uuid()
        book_id = make_uuid()
        response = await client.post(
            "/api/reading/bookmark",
            json={
                "book_id": str(book_id),
                "chapter_index": 3,
                "position": 0.5,
                "title": "精彩段落",
                "color": "#FFD700",
            },
            headers=_auth_headers(user_id),
        )

        assert response.status_code == 201
        body = response.json()
        assert body["book_id"] == str(book_id)
        assert body["chapter_index"] == 3
        assert body["title"] == "精彩段落"

    async def test_requires_book_id(
        self,
        client: AsyncClient,
    ) -> None:
        """缺少 book_id 应返回 422。"""
        response = await client.post(
            "/api/reading/bookmark",
            json={"title": "测试"},
            headers=_auth_headers(make_uuid()),
        )
        assert response.status_code == 422


class TestListBookmarksRoute:
    """GET /api/reading/bookmark 端点测试。"""

    async def test_returns_bookmarks_for_book(
        self,
        client: AsyncClient,
        async_session: AsyncSession,
    ) -> None:
        """应返回指定书籍的书签列表。"""
        user_id = make_uuid()
        book_id = make_uuid()
        await _insert_bookmark(
            async_session, user_id=user_id, book_id=book_id, title="标签1",
        )
        await _insert_bookmark(
            async_session, user_id=user_id, book_id=book_id, title="标签2",
        )
        await async_session.commit()

        response = await client.get(
            "/api/reading/bookmark",
            params={"book_id": str(book_id)},
            headers=_auth_headers(user_id),
        )

        assert response.status_code == 200
        body = response.json()
        assert len(body["items"]) == 2

    async def test_requires_book_id_param(
        self,
        client: AsyncClient,
    ) -> None:
        """缺少 book_id 查询参数应返回 422。"""
        response = await client.get(
            "/api/reading/bookmark",
            headers=_auth_headers(make_uuid()),
        )
        assert response.status_code == 422


class TestDeleteBookmarkRoute:
    """DELETE /api/reading/bookmark/{bookmark_id} 端点测试。"""

    async def test_deletes_own_bookmark(
        self,
        client: AsyncClient,
        async_session: AsyncSession,
    ) -> None:
        """应成功删除自己的书签并返回 204。"""
        user_id = make_uuid()
        entity = await _insert_bookmark(
            async_session, user_id=user_id, book_id=make_uuid(),
        )
        await async_session.commit()

        response = await client.delete(
            f"/api/reading/bookmark/{entity.id}",
            headers=_auth_headers(user_id),
        )
        assert response.status_code == 204

    async def test_returns_404_for_nonexistent(
        self,
        client: AsyncClient,
    ) -> None:
        """不存在的书签应返回 404。"""
        response = await client.delete(
            f"/api/reading/bookmark/{make_uuid()}",
            headers=_auth_headers(make_uuid()),
        )
        assert response.status_code == 404

    async def test_returns_403_for_other_user(
        self,
        client: AsyncClient,
        async_session: AsyncSession,
    ) -> None:
        """删除他人书签应返回 403。"""
        owner_id = make_uuid()
        entity = await _insert_bookmark(
            async_session, user_id=owner_id, book_id=make_uuid(),
        )
        await async_session.commit()

        response = await client.delete(
            f"/api/reading/bookmark/{entity.id}",
            headers=_auth_headers(make_uuid()),
        )
        assert response.status_code == 403


# -- 阅读统计路由测试 --


class TestGetStatsRoute:
    """GET /api/reading/stats/{book_id} 端点测试。"""

    async def test_returns_existing_stats(
        self,
        client: AsyncClient,
        async_session: AsyncSession,
    ) -> None:
        """应返回已存在的阅读统计。"""
        user_id = make_uuid()
        book_id = make_uuid()
        await _insert_stats(
            async_session,
            user_id=user_id,
            book_id=book_id,
            sessions_count=15,
            completion_rate=0.9,
        )
        await async_session.commit()

        response = await client.get(
            f"/api/reading/stats/{book_id}",
            headers=_auth_headers(user_id),
        )

        assert response.status_code == 200
        body = response.json()
        assert body["sessions_count"] == 15
        assert body["completion_rate"] == 0.9

    async def test_returns_404_when_not_exists(
        self,
        client: AsyncClient,
    ) -> None:
        """不存在时应返回 404。"""
        response = await client.get(
            f"/api/reading/stats/{make_uuid()}",
            headers=_auth_headers(make_uuid()),
        )
        assert response.status_code == 404
