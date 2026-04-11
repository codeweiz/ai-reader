"""健康检查端点测试。"""

from httpx import ASGITransport, AsyncClient

from app.main import app


class TestHealthCheck:
    """健康检查端点测试集。"""

    async def test_health_returns_200_with_correct_body(self) -> None:
        """GET /health 应返回 200 状态码和正确的 JSON 响应体。"""
        transport = ASGITransport(app=app)
        async with AsyncClient(transport=transport, base_url="http://test") as client:
            response = await client.get("/health")

        assert response.status_code == 200
        body = response.json()
        assert body["status"] == "healthy"
        assert body["service"] == "ai-reader-api"

    async def test_health_response_content_type_is_json(self) -> None:
        """GET /health 响应的 Content-Type 应为 application/json。"""
        transport = ASGITransport(app=app)
        async with AsyncClient(transport=transport, base_url="http://test") as client:
            response = await client.get("/health")

        assert "application/json" in response.headers["content-type"]
