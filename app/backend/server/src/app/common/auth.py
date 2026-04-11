"""认证与授权工具：密码哈希、JWT 令牌、请求认证。"""

from datetime import UTC, datetime, timedelta
from uuid import UUID

from fastapi import Header
from jose import JWTError, jwt
from passlib.context import CryptContext

from app.core.config import Settings, get_settings
from app.core.exceptions import AuthenticationError

_pwd_context = CryptContext(schemes=["bcrypt"], deprecated="auto")
_ALGORITHM = "HS256"


def hash_password(plain: str) -> str:
    """对明文密码进行 bcrypt 哈希。

    Args:
        plain: 明文密码

    Returns:
        哈希后的密码字符串
    """
    return _pwd_context.hash(plain)


def verify_password(plain: str, hashed: str) -> bool:
    """验证明文密码是否与哈希值匹配。

    Args:
        plain: 明文密码
        hashed: 存储的哈希密码

    Returns:
        匹配返回 True，否则 False
    """
    return _pwd_context.verify(plain, hashed)


def create_access_token(
    user_id: UUID,
    settings: Settings | None = None,
) -> str:
    """创建 JWT 访问令牌。

    Args:
        user_id: 用户 UUID，写入 token 的 sub 字段
        settings: 应用配置，默认通过 get_settings() 获取

    Returns:
        编码后的 JWT 字符串
    """
    if settings is None:
        settings = get_settings()
    expire = datetime.now(UTC) + timedelta(
        minutes=settings.ACCESS_TOKEN_EXPIRE_MINUTES,
    )
    payload = {"sub": str(user_id), "exp": expire}
    return jwt.encode(payload, settings.SECRET_KEY, algorithm=_ALGORITHM)


def decode_access_token(
    token: str,
    settings: Settings | None = None,
) -> UUID:
    """解码并验证 JWT 访问令牌。

    Args:
        token: JWT 字符串
        settings: 应用配置，默认通过 get_settings() 获取

    Returns:
        令牌中携带的用户 UUID

    Raises:
        AuthenticationError: 令牌无效、过期或格式错误时抛出
    """
    if settings is None:
        settings = get_settings()
    try:
        payload = jwt.decode(token, settings.SECRET_KEY, algorithms=[_ALGORITHM])
        sub = payload.get("sub")
        if sub is None:
            raise AuthenticationError("令牌缺少用户标识")
        return UUID(sub)
    except JWTError:
        raise AuthenticationError("令牌无效或已过期")
    except ValueError:
        raise AuthenticationError("令牌中用户标识格式错误")


def get_current_user_id(
    authorization: str = Header(..., alias="Authorization"),
) -> UUID:
    """FastAPI 依赖：从 Authorization 请求头解析当前用户 ID。

    期望格式：Bearer <token>

    Args:
        authorization: HTTP Authorization 请求头

    Returns:
        当前用户 UUID

    Raises:
        AuthenticationError: 请求头格式错误或令牌无效
    """
    if not authorization.startswith("Bearer "):
        raise AuthenticationError("认证头格式错误，期望 Bearer <token>")
    token = authorization[7:]
    return decode_access_token(token)
