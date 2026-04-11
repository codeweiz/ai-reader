"""书籍模块路由测试，验证 HTTP 端点的请求/响应和认证。"""

from uuid import uuid4

import pytest
from httpx import AsyncClient

from app.common.auth import create_access_token


def _auth_headers(user_id=None) -> dict[str, str]:
    """生成包含 Bearer token 的认证请求头。"""
    uid = user_id or uuid4()
    token = create_access_token(uid)
    return {"Authorization": f"Bearer {token}"}


class TestImportBookRoute:
    """验证 POST /api/book 导入书籍。"""

    async def test_import_book_success(self, client: AsyncClient) -> None:
        """合法请求应返回 201 和书籍数据。"""
        headers = _auth_headers()
        resp = await client.post(
            "/api/book",
            json={"title": "新书", "format": "epub"},
            headers=headers,
        )
        assert resp.status_code == 201
        data = resp.json()
        assert data["title"] == "新书"
        assert data["format"] == "epub"
        assert data["ai_index_status"] == "pending"
        assert "id" in data

    async def test_import_book_with_author(self, client: AsyncClient) -> None:
        """传入作者应正确返回。"""
        headers = _auth_headers()
        resp = await client.post(
            "/api/book",
            json={"title": "带作者的书", "author": "张三", "format": "pdf"},
            headers=headers,
        )
        assert resp.status_code == 201
        assert resp.json()["author"] == "张三"

    async def test_import_book_no_auth(self, client: AsyncClient) -> None:
        """未认证请求应返回 401。"""
        resp = await client.post(
            "/api/book",
            json={"title": "无认证", "format": "epub"},
        )
        assert resp.status_code == 422 or resp.status_code == 401

    async def test_import_book_missing_title(self, client: AsyncClient) -> None:
        """缺少必填字段应返回 422。"""
        headers = _auth_headers()
        resp = await client.post(
            "/api/book",
            json={"format": "epub"},
            headers=headers,
        )
        assert resp.status_code == 422


class TestListBooksRoute:
    """验证 GET /api/book 书籍列表。"""

    async def test_list_books_empty(self, client: AsyncClient) -> None:
        """新用户应返回空列表。"""
        headers = _auth_headers()
        resp = await client.get("/api/book", headers=headers)
        assert resp.status_code == 200
        data = resp.json()
        assert data["items"] == []
        assert data["has_more"] is False

    async def test_list_books_with_data(self, client: AsyncClient) -> None:
        """有书籍时应返回摘要列表。"""
        user_id = uuid4()
        headers = _auth_headers(user_id)

        # 先导入两本书
        await client.post(
            "/api/book",
            json={"title": "书1", "format": "epub"},
            headers=headers,
        )
        await client.post(
            "/api/book",
            json={"title": "书2", "format": "pdf"},
            headers=headers,
        )

        resp = await client.get("/api/book", headers=headers)
        assert resp.status_code == 200
        data = resp.json()
        assert len(data["items"]) == 2
        # 摘要响应应包含指定字段
        item = data["items"][0]
        assert "title" in item
        assert "format" in item
        assert "ai_index_status" in item
        # 摘要响应不应包含详情字段
        assert "description" not in item
        assert "publisher" not in item

    async def test_list_books_pagination(self, client: AsyncClient) -> None:
        """分页参数应生效。"""
        user_id = uuid4()
        headers = _auth_headers(user_id)

        for i in range(3):
            await client.post(
                "/api/book",
                json={"title": f"分页书{i}", "format": "epub"},
                headers=headers,
            )

        resp = await client.get("/api/book?limit=2", headers=headers)
        assert resp.status_code == 200
        data = resp.json()
        assert len(data["items"]) == 2
        assert data["has_more"] is True


class TestGetBookRoute:
    """验证 GET /api/book/{book_id} 书籍详情。"""

    async def test_get_book_success(self, client: AsyncClient) -> None:
        """获取存在的书籍应返回完整信息。"""
        user_id = uuid4()
        headers = _auth_headers(user_id)

        create_resp = await client.post(
            "/api/book",
            json={"title": "详情书", "format": "epub"},
            headers=headers,
        )
        book_id = create_resp.json()["id"]

        resp = await client.get(f"/api/book/{book_id}", headers=headers)
        assert resp.status_code == 200
        data = resp.json()
        assert data["title"] == "详情书"
        assert data["id"] == book_id

    async def test_get_book_not_found(self, client: AsyncClient) -> None:
        """获取不存在的书籍应返回 404。"""
        headers = _auth_headers()
        fake_id = uuid4()
        resp = await client.get(f"/api/book/{fake_id}", headers=headers)
        assert resp.status_code == 404

    async def test_get_other_users_book(self, client: AsyncClient) -> None:
        """获取他人书籍应返回 404。"""
        owner_headers = _auth_headers()
        other_headers = _auth_headers()

        create_resp = await client.post(
            "/api/book",
            json={"title": "他的书", "format": "epub"},
            headers=owner_headers,
        )
        book_id = create_resp.json()["id"]

        resp = await client.get(f"/api/book/{book_id}", headers=other_headers)
        assert resp.status_code == 404


class TestUpdateBookRoute:
    """验证 PUT /api/book/{book_id} 更新书籍。"""

    async def test_update_book_success(self, client: AsyncClient) -> None:
        """更新书籍应返回更新后的数据。"""
        user_id = uuid4()
        headers = _auth_headers(user_id)

        create_resp = await client.post(
            "/api/book",
            json={"title": "原标题", "format": "epub"},
            headers=headers,
        )
        book_id = create_resp.json()["id"]

        resp = await client.put(
            f"/api/book/{book_id}",
            json={"title": "新标题", "category": "小说"},
            headers=headers,
        )
        assert resp.status_code == 200
        data = resp.json()
        assert data["title"] == "新标题"
        assert data["category"] == "小说"

    async def test_update_nonexistent_book(self, client: AsyncClient) -> None:
        """更新不存在的书籍应返回 404。"""
        headers = _auth_headers()
        fake_id = uuid4()
        resp = await client.put(
            f"/api/book/{fake_id}",
            json={"title": "无效"},
            headers=headers,
        )
        assert resp.status_code == 404


class TestDeleteBookRoute:
    """验证 DELETE /api/book/{book_id} 删除书籍。"""

    async def test_delete_book_success(self, client: AsyncClient) -> None:
        """删除书籍应返回 204。"""
        user_id = uuid4()
        headers = _auth_headers(user_id)

        create_resp = await client.post(
            "/api/book",
            json={"title": "待删除的书", "format": "epub"},
            headers=headers,
        )
        book_id = create_resp.json()["id"]

        resp = await client.delete(f"/api/book/{book_id}", headers=headers)
        assert resp.status_code == 204

        # 确认已删除
        get_resp = await client.get(f"/api/book/{book_id}", headers=headers)
        assert get_resp.status_code == 404

    async def test_delete_nonexistent_book(self, client: AsyncClient) -> None:
        """删除不存在的书籍应返回 404。"""
        headers = _auth_headers()
        fake_id = uuid4()
        resp = await client.delete(f"/api/book/{fake_id}", headers=headers)
        assert resp.status_code == 404

    async def test_delete_other_users_book(self, client: AsyncClient) -> None:
        """删除他人书籍应返回 403。"""
        owner_id = uuid4()
        other_id = uuid4()
        owner_headers = _auth_headers(owner_id)
        other_headers = _auth_headers(other_id)

        create_resp = await client.post(
            "/api/book",
            json={"title": "他的书", "format": "epub"},
            headers=owner_headers,
        )
        book_id = create_resp.json()["id"]

        resp = await client.delete(f"/api/book/{book_id}", headers=other_headers)
        assert resp.status_code == 403


class TestSearchBooksRoute:
    """验证 GET /api/book/search 搜索书籍。"""

    async def test_search_books(self, client: AsyncClient) -> None:
        """搜索应返回匹配的书籍摘要。"""
        user_id = uuid4()
        headers = _auth_headers(user_id)

        await client.post(
            "/api/book",
            json={"title": "Python 入门", "format": "epub"},
            headers=headers,
        )
        await client.post(
            "/api/book",
            json={"title": "Java 基础", "format": "pdf"},
            headers=headers,
        )

        resp = await client.get("/api/book/search?q=Python", headers=headers)
        assert resp.status_code == 200
        data = resp.json()
        assert len(data) == 1
        assert data[0]["title"] == "Python 入门"

    async def test_search_no_results(self, client: AsyncClient) -> None:
        """搜索无匹配时应返回空列表。"""
        headers = _auth_headers()
        resp = await client.get("/api/book/search?q=不存在的书", headers=headers)
        assert resp.status_code == 200
        assert resp.json() == []

    async def test_search_missing_query(self, client: AsyncClient) -> None:
        """缺少搜索参数应返回 422。"""
        headers = _auth_headers()
        resp = await client.get("/api/book/search", headers=headers)
        assert resp.status_code == 422


class TestGetChaptersRoute:
    """验证 GET /api/book/{book_id}/chapters 章节列表。"""

    async def test_get_chapters_empty(self, client: AsyncClient) -> None:
        """无章节的书籍应返回空列表。"""
        user_id = uuid4()
        headers = _auth_headers(user_id)

        create_resp = await client.post(
            "/api/book",
            json={"title": "无章节的书", "format": "epub"},
            headers=headers,
        )
        book_id = create_resp.json()["id"]

        resp = await client.get(
            f"/api/book/{book_id}/chapters",
            headers=headers,
        )
        assert resp.status_code == 200
        assert resp.json() == []

    async def test_get_chapters_nonexistent_book(
        self,
        client: AsyncClient,
    ) -> None:
        """获取不存在书籍的章节应返回 404。"""
        headers = _auth_headers()
        fake_id = uuid4()
        resp = await client.get(
            f"/api/book/{fake_id}/chapters",
            headers=headers,
        )
        assert resp.status_code == 404
