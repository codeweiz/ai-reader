"""全局异常定义，所有业务异常继承 AppError 基类。"""


class AppError(Exception):
    """应用异常基类，携带 HTTP 状态码和业务错误码。"""

    def __init__(
        self,
        message: str,
        status_code: int = 500,
        error_code: str = "INTERNAL_ERROR",
    ) -> None:
        self.message = message
        self.status_code = status_code
        self.error_code = error_code
        super().__init__(message)


class NotFoundError(AppError):
    """资源不存在异常。"""

    def __init__(self, message: str = "资源不存在") -> None:
        super().__init__(message, status_code=404, error_code="NOT_FOUND")


class ValidationError(AppError):
    """请求参数校验失败异常。"""

    def __init__(self, message: str = "请求参数有误") -> None:
        super().__init__(message, status_code=422, error_code="VALIDATION_ERROR")


class AuthenticationError(AppError):
    """认证失败异常。"""

    def __init__(self, message: str = "认证失败") -> None:
        super().__init__(message, status_code=401, error_code="AUTHENTICATION_ERROR")


class AuthorizationError(AppError):
    """权限不足异常。"""

    def __init__(self, message: str = "权限不足") -> None:
        super().__init__(message, status_code=403, error_code="AUTHORIZATION_ERROR")
