"""Redis 缓存连接与操作封装。"""

import logging
from collections.abc import AsyncGenerator

import redis.asyncio as aioredis

from app.core.config import get_settings

logger = logging.getLogger(__name__)

# 全局 Redis 连接池（惰性初始化）
_redis_pool: aioredis.Redis | None = None


def get_redis_client() -> aioredis.Redis:
    """获取全局 Redis 客户端单例。"""
    global _redis_pool
    if _redis_pool is None:
        settings = get_settings()
        _redis_pool = aioredis.from_url(
            settings.REDIS_URL,
            decode_responses=True,
        )
    return _redis_pool


async def get_redis() -> AsyncGenerator[aioredis.Redis, None]:
    """FastAPI 依赖：提供 Redis 客户端。"""
    client = get_redis_client()
    yield client


class CacheService:
    """简单的 Redis 缓存操作封装。"""

    def __init__(self, client: aioredis.Redis) -> None:
        self._client = client

    async def get(self, key: str) -> str | None:
        """获取缓存值。"""
        value = await self._client.get(key)
        return value

    async def set(self, key: str, value: str, expire: int | None = None) -> None:
        """设置缓存值。

        Args:
            key: 缓存键
            value: 缓存值
            expire: 过期时间（秒），None 表示不过期
        """
        if expire is not None:
            await self._client.set(key, value, ex=expire)
        else:
            await self._client.set(key, value)

    async def delete(self, key: str) -> None:
        """删除缓存键。"""
        await self._client.delete(key)


def reset_redis() -> None:
    """重置全局 Redis 客户端，用于测试场景。"""
    global _redis_pool
    _redis_pool = None
