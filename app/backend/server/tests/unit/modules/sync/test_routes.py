"""同步模块路由测试。"""

from httpx import ASGITransport, AsyncClient

from app.main import app


class TestSyncPush:
    """POST /api/sync/push 端点测试集。"""

    async def test_push_empty_items_returns_zero_applied(self) -> None:
        """推送空变更列表应返回 applied=0。"""
        transport = ASGITransport(app=app)
        async with AsyncClient(transport=transport, base_url="http://test") as client:
            response = await client.post(
                "/api/sync/push",
                json={
                    "device_id": "test-device-001",
                    "items": [],
                },
            )

        assert response.status_code == 200
        body = response.json()
        assert body["applied"] == 0
        assert body["conflicts"] == []

    async def test_push_with_items_returns_correct_applied_count(self) -> None:
        """推送多条变更应返回正确的 applied 数量。"""
        items = [
            {
                "entity_type": "book",
                "entity_id": "550e8400-e29b-41d4-a716-446655440000",
                "action": "create",
                "data": {"title": "测试书籍"},
                "client_timestamp": "2026-04-11T10:00:00Z",
            },
            {
                "entity_type": "note",
                "entity_id": "550e8400-e29b-41d4-a716-446655440001",
                "action": "update",
                "data": {"content": "更新的笔记内容"},
                "client_timestamp": "2026-04-11T10:01:00Z",
            },
        ]

        transport = ASGITransport(app=app)
        async with AsyncClient(transport=transport, base_url="http://test") as client:
            response = await client.post(
                "/api/sync/push",
                json={
                    "device_id": "test-device-001",
                    "items": items,
                },
            )

        assert response.status_code == 200
        body = response.json()
        assert body["applied"] == 2

    async def test_push_missing_device_id_returns_422(self) -> None:
        """缺少 device_id 字段应返回 422 校验错误。"""
        transport = ASGITransport(app=app)
        async with AsyncClient(transport=transport, base_url="http://test") as client:
            response = await client.post(
                "/api/sync/push",
                json={"items": []},
            )

        assert response.status_code == 422


class TestSyncPull:
    """POST /api/sync/pull 端点测试集。"""

    async def test_pull_returns_empty_changes_and_server_timestamp(self) -> None:
        """拉取变更应返回空列表和服务端时间戳。"""
        transport = ASGITransport(app=app)
        async with AsyncClient(transport=transport, base_url="http://test") as client:
            response = await client.post(
                "/api/sync/pull",
                json={
                    "device_id": "test-device-001",
                    "since": "2026-04-01T00:00:00Z",
                },
            )

        assert response.status_code == 200
        body = response.json()
        assert body["changes"] == []
        assert "server_timestamp" in body

    async def test_pull_missing_since_returns_422(self) -> None:
        """缺少 since 字段应返回 422 校验错误。"""
        transport = ASGITransport(app=app)
        async with AsyncClient(transport=transport, base_url="http://test") as client:
            response = await client.post(
                "/api/sync/pull",
                json={"device_id": "test-device-001"},
            )

        assert response.status_code == 422
