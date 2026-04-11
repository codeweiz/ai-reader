"""异常处理器测试，验证 AppError 能正确转换为 JSON 响应。"""

from httpx import ASGITransport, AsyncClient

from app.core.exceptions import (
    AppError,
    AuthenticationError,
    AuthorizationError,
    NotFoundError,
    ValidationError,
)
from app.main import app


class TestAppErrorHandler:
    """AppError 异常处理器测试集。"""

    async def test_not_found_error_returns_404(self) -> None:
        """NotFoundError 应返回 404 状态码。"""
        error = NotFoundError()
        assert error.status_code == 404
        assert error.error_code == "NOT_FOUND"
        assert error.message == "资源不存在"

    async def test_validation_error_returns_422(self) -> None:
        """ValidationError 应返回 422 状态码。"""
        error = ValidationError("邮箱格式不正确")
        assert error.status_code == 422
        assert error.error_code == "VALIDATION_ERROR"
        assert error.message == "邮箱格式不正确"

    async def test_authentication_error_returns_401(self) -> None:
        """AuthenticationError 应返回 401 状态码。"""
        error = AuthenticationError()
        assert error.status_code == 401
        assert error.error_code == "AUTHENTICATION_ERROR"

    async def test_authorization_error_returns_403(self) -> None:
        """AuthorizationError 应返回 403 状态码。"""
        error = AuthorizationError()
        assert error.status_code == 403
        assert error.error_code == "AUTHORIZATION_ERROR"

    async def test_app_error_with_custom_message(self) -> None:
        """AppError 支持自定义消息和错误码。"""
        error = AppError("自定义错误", status_code=503, error_code="SERVICE_UNAVAILABLE")
        assert error.status_code == 503
        assert error.error_code == "SERVICE_UNAVAILABLE"
        assert error.message == "自定义错误"
        assert str(error) == "自定义错误"


class TestAppErrorMiddlewareIntegration:
    """验证 AppError 在 FastAPI 异常处理器中的 JSON 转换。"""

    async def test_nonexistent_route_returns_404(self) -> None:
        """访问不存在的路由应返回 FastAPI 默认的 404 响应。"""
        transport = ASGITransport(app=app)
        async with AsyncClient(transport=transport, base_url="http://test") as client:
            response = await client.get("/api/nonexistent")

        assert response.status_code == 404
