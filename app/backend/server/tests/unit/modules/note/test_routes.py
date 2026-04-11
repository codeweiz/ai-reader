"""笔记模块路由测试，使用真实数据库和 HTTP 客户端验证所有端点。"""

import uuid
from uuid import UUID

from httpx import AsyncClient
from sqlalchemy.ext.asyncio import AsyncSession

from app.common.auth import create_access_token
from app.modules.note.entity import NoteEntity
from app.modules.note.entity_vocabulary import VocabularyEntity
from tests.helpers import make_uuid


def _auth_headers(user_id: UUID) -> dict[str, str]:
    """生成带 JWT 的认证请求头。"""
    token = create_access_token(user_id)
    return {"Authorization": f"Bearer {token}"}


async def _insert_note(
    session: AsyncSession,
    *,
    user_id: uuid.UUID,
    book_id: uuid.UUID | None = None,
    content: str = "测试笔记",
    note_type: str = "note",
    **kwargs: object,
) -> NoteEntity:
    """向数据库插入一条测试笔记记录。"""
    entity = NoteEntity(
        id=kwargs.pop("id", make_uuid()),
        user_id=user_id,
        book_id=book_id or make_uuid(),
        content=content,
        note_type=note_type,
        **kwargs,
    )
    session.add(entity)
    await session.flush()
    return entity


async def _insert_vocabulary(
    session: AsyncSession,
    *,
    user_id: uuid.UUID,
    book_id: uuid.UUID | None = None,
    word: str = "test",
    **kwargs: object,
) -> VocabularyEntity:
    """向数据库插入一条测试生词记录。"""
    entity = VocabularyEntity(
        id=kwargs.pop("id", make_uuid()),
        user_id=user_id,
        book_id=book_id or make_uuid(),
        word=word,
        mastery_level=kwargs.pop("mastery_level", "new"),
        review_count=kwargs.pop("review_count", 0),
        **kwargs,
    )
    session.add(entity)
    await session.flush()
    return entity


# -- 笔记路由测试 --


class TestCreateNoteRoute:
    """POST /api/note 端点测试。"""

    async def test_creates_note(self, client: AsyncClient) -> None:
        """应成功创建笔记并返回 200。"""
        user_id = make_uuid()
        book_id = make_uuid()
        response = await client.post(
            "/api/note",
            json={
                "book_id": str(book_id),
                "content": "这是一条新笔记",
                "highlight": "高亮文本",
                "note_type": "highlight",
                "color": "#FFD700",
            },
            headers=_auth_headers(user_id),
        )

        assert response.status_code == 200
        body = response.json()
        assert body["content"] == "这是一条新笔记"
        assert body["highlight"] == "高亮文本"
        assert body["note_type"] == "highlight"
        assert body["color"] == "#FFD700"
        assert body["user_id"] == str(user_id)
        assert body["book_id"] == str(book_id)

    async def test_creates_note_minimal(self, client: AsyncClient) -> None:
        """仅提供必需字段应成功创建。"""
        response = await client.post(
            "/api/note",
            json={
                "book_id": str(make_uuid()),
                "content": "最小笔记",
            },
            headers=_auth_headers(make_uuid()),
        )

        assert response.status_code == 200
        body = response.json()
        assert body["content"] == "最小笔记"
        assert body["note_type"] == "note"

    async def test_requires_auth(self, client: AsyncClient) -> None:
        """未认证应返回 422（缺少 Authorization 头）。"""
        response = await client.post(
            "/api/note",
            json={"book_id": str(make_uuid()), "content": "无认证"},
        )
        assert response.status_code == 422


class TestListNotesRoute:
    """GET /api/note 端点测试。"""

    async def test_returns_notes_for_book(
        self,
        client: AsyncClient,
        async_session: AsyncSession,
    ) -> None:
        """按 book_id 筛选应返回对应书籍的笔记。"""
        user_id = make_uuid()
        book_id = make_uuid()
        await _insert_note(async_session, user_id=user_id, book_id=book_id, content="笔记A")
        await _insert_note(async_session, user_id=user_id, book_id=book_id, content="笔记B")
        await _insert_note(async_session, user_id=user_id, book_id=make_uuid(), content="其他")
        await async_session.commit()

        response = await client.get(
            "/api/note",
            params={"book_id": str(book_id)},
            headers=_auth_headers(user_id),
        )

        assert response.status_code == 200
        body = response.json()
        assert len(body["items"]) == 2
        assert all(item["book_id"] == str(book_id) for item in body["items"])

    async def test_returns_all_notes_without_book_id(
        self,
        client: AsyncClient,
        async_session: AsyncSession,
    ) -> None:
        """不传 book_id 应返回用户的全部笔记。"""
        user_id = make_uuid()
        await _insert_note(async_session, user_id=user_id, book_id=make_uuid())
        await _insert_note(async_session, user_id=user_id, book_id=make_uuid())
        await async_session.commit()

        response = await client.get(
            "/api/note",
            headers=_auth_headers(user_id),
        )

        assert response.status_code == 200
        body = response.json()
        assert len(body["items"]) >= 2

    async def test_pagination(
        self,
        client: AsyncClient,
        async_session: AsyncSession,
    ) -> None:
        """应支持 limit 分页。"""
        user_id = make_uuid()
        for _ in range(3):
            await _insert_note(async_session, user_id=user_id)
        await async_session.commit()

        response = await client.get(
            "/api/note",
            params={"limit": 2},
            headers=_auth_headers(user_id),
        )

        assert response.status_code == 200
        body = response.json()
        assert len(body["items"]) == 2
        assert body["has_more"] is True


class TestGetNoteRoute:
    """GET /api/note/{note_id} 端点测试。"""

    async def test_returns_note(
        self,
        client: AsyncClient,
        async_session: AsyncSession,
    ) -> None:
        """应返回指定笔记。"""
        user_id = make_uuid()
        entity = await _insert_note(async_session, user_id=user_id, content="详情笔记")
        await async_session.commit()

        response = await client.get(
            f"/api/note/{entity.id}",
            headers=_auth_headers(user_id),
        )

        assert response.status_code == 200
        assert response.json()["content"] == "详情笔记"

    async def test_returns_404_for_nonexistent(self, client: AsyncClient) -> None:
        """不存在时应返回 404。"""
        response = await client.get(
            f"/api/note/{make_uuid()}",
            headers=_auth_headers(make_uuid()),
        )
        assert response.status_code == 404

    async def test_returns_404_for_other_user(
        self,
        client: AsyncClient,
        async_session: AsyncSession,
    ) -> None:
        """查看他人笔记应返回 404。"""
        entity = await _insert_note(async_session, user_id=make_uuid())
        await async_session.commit()

        response = await client.get(
            f"/api/note/{entity.id}",
            headers=_auth_headers(make_uuid()),
        )
        assert response.status_code == 404


class TestUpdateNoteRoute:
    """PUT /api/note/{note_id} 端点测试。"""

    async def test_updates_note(
        self,
        client: AsyncClient,
        async_session: AsyncSession,
    ) -> None:
        """应成功更新笔记。"""
        user_id = make_uuid()
        entity = await _insert_note(
            async_session, user_id=user_id, content="原始内容",
        )
        await async_session.commit()

        response = await client.put(
            f"/api/note/{entity.id}",
            json={"content": "更新后内容"},
            headers=_auth_headers(user_id),
        )

        assert response.status_code == 200
        assert response.json()["content"] == "更新后内容"

    async def test_returns_404_for_nonexistent(self, client: AsyncClient) -> None:
        """更新不存在的笔记应返回 404。"""
        response = await client.put(
            f"/api/note/{make_uuid()}",
            json={"content": "无效"},
            headers=_auth_headers(make_uuid()),
        )
        assert response.status_code == 404

    async def test_returns_404_for_other_user(
        self,
        client: AsyncClient,
        async_session: AsyncSession,
    ) -> None:
        """更新他人笔记应返回 404。"""
        entity = await _insert_note(async_session, user_id=make_uuid())
        await async_session.commit()

        response = await client.put(
            f"/api/note/{entity.id}",
            json={"content": "无权修改"},
            headers=_auth_headers(make_uuid()),
        )
        assert response.status_code == 404


class TestDeleteNoteRoute:
    """DELETE /api/note/{note_id} 端点测试。"""

    async def test_deletes_own_note(
        self,
        client: AsyncClient,
        async_session: AsyncSession,
    ) -> None:
        """应成功删除自己的笔记并返回 204。"""
        user_id = make_uuid()
        entity = await _insert_note(async_session, user_id=user_id)
        await async_session.commit()

        response = await client.delete(
            f"/api/note/{entity.id}",
            headers=_auth_headers(user_id),
        )
        assert response.status_code == 204

    async def test_returns_404_for_nonexistent(self, client: AsyncClient) -> None:
        """不存在的笔记应返回 404。"""
        response = await client.delete(
            f"/api/note/{make_uuid()}",
            headers=_auth_headers(make_uuid()),
        )
        assert response.status_code == 404

    async def test_returns_403_for_other_user(
        self,
        client: AsyncClient,
        async_session: AsyncSession,
    ) -> None:
        """删除他人笔记应返回 403。"""
        owner_id = make_uuid()
        entity = await _insert_note(async_session, user_id=owner_id)
        await async_session.commit()

        response = await client.delete(
            f"/api/note/{entity.id}",
            headers=_auth_headers(make_uuid()),
        )
        assert response.status_code == 403


# -- 生词路由测试 --


class TestAddVocabularyRoute:
    """POST /api/note/vocabulary 端点测试。"""

    async def test_adds_vocabulary(self, client: AsyncClient) -> None:
        """应成功添加生词。"""
        user_id = make_uuid()
        book_id = make_uuid()
        response = await client.post(
            "/api/note/vocabulary",
            json={
                "book_id": str(book_id),
                "word": "serendipity",
                "context_sentence": "A happy serendipity.",
                "chapter_index": 2,
            },
            headers=_auth_headers(user_id),
        )

        assert response.status_code == 200
        body = response.json()
        assert body["word"] == "serendipity"
        assert body["context_sentence"] == "A happy serendipity."
        assert body["user_id"] == str(user_id)
        assert body["mastery_level"] == "new"

    async def test_adds_vocabulary_minimal(self, client: AsyncClient) -> None:
        """仅提供必需字段应成功添加。"""
        response = await client.post(
            "/api/note/vocabulary",
            json={
                "book_id": str(make_uuid()),
                "word": "ephemeral",
            },
            headers=_auth_headers(make_uuid()),
        )

        assert response.status_code == 200
        assert response.json()["word"] == "ephemeral"

    async def test_requires_auth(self, client: AsyncClient) -> None:
        """未认证应返回 422。"""
        response = await client.post(
            "/api/note/vocabulary",
            json={"book_id": str(make_uuid()), "word": "test"},
        )
        assert response.status_code == 422


class TestListVocabularyRoute:
    """GET /api/note/vocabulary 端点测试。"""

    async def test_returns_vocabulary_list(
        self,
        client: AsyncClient,
        async_session: AsyncSession,
    ) -> None:
        """应返回用户的生词列表。"""
        user_id = make_uuid()
        await _insert_vocabulary(async_session, user_id=user_id, word="word1")
        await _insert_vocabulary(async_session, user_id=user_id, word="word2")
        await async_session.commit()

        response = await client.get(
            "/api/note/vocabulary",
            headers=_auth_headers(user_id),
        )

        assert response.status_code == 200
        body = response.json()
        assert len(body["items"]) >= 2

    async def test_pagination(
        self,
        client: AsyncClient,
        async_session: AsyncSession,
    ) -> None:
        """应支持 limit 分页。"""
        user_id = make_uuid()
        for i in range(3):
            await _insert_vocabulary(
                async_session, user_id=user_id, word=f"paged_{i}",
            )
        await async_session.commit()

        response = await client.get(
            "/api/note/vocabulary",
            params={"limit": 2},
            headers=_auth_headers(user_id),
        )

        assert response.status_code == 200
        body = response.json()
        assert len(body["items"]) == 2
        assert body["has_more"] is True


class TestListVocabularyForReviewRoute:
    """GET /api/note/vocabulary/review 端点测试。"""

    async def test_returns_review_list(
        self,
        client: AsyncClient,
        async_session: AsyncSession,
    ) -> None:
        """应返回待复习的生词列表。"""
        user_id = make_uuid()
        await _insert_vocabulary(async_session, user_id=user_id, word="review1")
        await _insert_vocabulary(async_session, user_id=user_id, word="review2")
        await async_session.commit()

        response = await client.get(
            "/api/note/vocabulary/review",
            headers=_auth_headers(user_id),
        )

        assert response.status_code == 200
        body = response.json()
        assert isinstance(body, list)
        assert len(body) >= 2

    async def test_respects_limit(
        self,
        client: AsyncClient,
        async_session: AsyncSession,
    ) -> None:
        """应遵守 limit 参数。"""
        user_id = make_uuid()
        for i in range(5):
            await _insert_vocabulary(
                async_session, user_id=user_id, word=f"limit_{i}",
            )
        await async_session.commit()

        response = await client.get(
            "/api/note/vocabulary/review",
            params={"limit": 3},
            headers=_auth_headers(user_id),
        )

        assert response.status_code == 200
        assert len(response.json()) <= 3


class TestUpdateVocabularyRoute:
    """PUT /api/note/vocabulary/{vocab_id} 端点测试。"""

    async def test_updates_vocabulary(
        self,
        client: AsyncClient,
        async_session: AsyncSession,
    ) -> None:
        """应成功更新生词信息。"""
        user_id = make_uuid()
        entity = await _insert_vocabulary(
            async_session, user_id=user_id, word="to_update",
        )
        await async_session.commit()

        response = await client.put(
            f"/api/note/vocabulary/{entity.id}",
            json={"mastery_level": "familiar", "definition": "释义"},
            headers=_auth_headers(user_id),
        )

        assert response.status_code == 200
        body = response.json()
        assert body["mastery_level"] == "familiar"
        assert body["definition"] == "释义"

    async def test_returns_404_for_nonexistent(self, client: AsyncClient) -> None:
        """更新不存在的生词应返回 404。"""
        response = await client.put(
            f"/api/note/vocabulary/{make_uuid()}",
            json={"mastery_level": "known"},
            headers=_auth_headers(make_uuid()),
        )
        assert response.status_code == 404

    async def test_returns_404_for_other_user(
        self,
        client: AsyncClient,
        async_session: AsyncSession,
    ) -> None:
        """更新他人生词应返回 404。"""
        entity = await _insert_vocabulary(async_session, user_id=make_uuid())
        await async_session.commit()

        response = await client.put(
            f"/api/note/vocabulary/{entity.id}",
            json={"mastery_level": "known"},
            headers=_auth_headers(make_uuid()),
        )
        assert response.status_code == 404


class TestDeleteVocabularyRoute:
    """DELETE /api/note/vocabulary/{vocab_id} 端点测试。"""

    async def test_deletes_own_vocabulary(
        self,
        client: AsyncClient,
        async_session: AsyncSession,
    ) -> None:
        """应成功删除自己的生词并返回 204。"""
        user_id = make_uuid()
        entity = await _insert_vocabulary(async_session, user_id=user_id)
        await async_session.commit()

        response = await client.delete(
            f"/api/note/vocabulary/{entity.id}",
            headers=_auth_headers(user_id),
        )
        assert response.status_code == 204

    async def test_returns_404_for_nonexistent(self, client: AsyncClient) -> None:
        """不存在的生词应返回 404。"""
        response = await client.delete(
            f"/api/note/vocabulary/{make_uuid()}",
            headers=_auth_headers(make_uuid()),
        )
        assert response.status_code == 404

    async def test_returns_403_for_other_user(
        self,
        client: AsyncClient,
        async_session: AsyncSession,
    ) -> None:
        """删除他人生词应返回 403。"""
        owner_id = make_uuid()
        entity = await _insert_vocabulary(async_session, user_id=owner_id)
        await async_session.commit()

        response = await client.delete(
            f"/api/note/vocabulary/{entity.id}",
            headers=_auth_headers(make_uuid()),
        )
        assert response.status_code == 403
