"""数据库连接与会话管理，提供异步 SQLAlchemy 引擎和声明基类。"""

import uuid
from collections.abc import AsyncGenerator
from datetime import datetime

from sqlalchemy import DateTime, func
from sqlalchemy.dialects.postgresql import UUID
from sqlalchemy.ext.asyncio import (
    AsyncEngine,
    AsyncSession,
    async_sessionmaker,
    create_async_engine,
)
from sqlalchemy.orm import DeclarativeBase, Mapped, mapped_column

from app.core.config import get_settings


class Base(DeclarativeBase):
    """SQLAlchemy 声明基类，提供公共字段。"""

    pass


class TimestampMixin:
    """时间戳 Mixin，提供 created_at 和 updated_at 公共字段。"""

    created_at: Mapped[datetime] = mapped_column(
        DateTime(timezone=True),
        server_default=func.now(),
        nullable=False,
    )
    updated_at: Mapped[datetime] = mapped_column(
        DateTime(timezone=True),
        server_default=func.now(),
        onupdate=func.now(),
        nullable=False,
    )


class SoftDeleteMixin:
    """软删除 Mixin，提供 deleted_at 字段支持同步删除传播。"""

    deleted_at: Mapped[datetime | None] = mapped_column(
        DateTime(timezone=True),
        nullable=True,
    )


class UUIDMixin:
    """UUID 主键 Mixin。"""

    id: Mapped[uuid.UUID] = mapped_column(
        UUID(as_uuid=True),
        primary_key=True,
        default=uuid.uuid4,
    )


def _create_engine(database_url: str, echo: bool = False) -> AsyncEngine:
    """创建异步数据库引擎。"""
    return create_async_engine(database_url, echo=echo)


def _create_session_factory(engine: AsyncEngine) -> async_sessionmaker[AsyncSession]:
    """创建异步会话工厂。"""
    return async_sessionmaker(engine, class_=AsyncSession, expire_on_commit=False)


# 全局引擎和会话工厂（惰性初始化）
_engine = None
_session_factory = None


def get_engine() -> AsyncEngine:
    """获取全局异步引擎单例。"""
    global _engine
    if _engine is None:
        settings = get_settings()
        _engine = _create_engine(settings.DATABASE_URL, settings.DATABASE_ECHO)
    return _engine


def get_session_factory() -> async_sessionmaker[AsyncSession]:
    """获取全局会话工厂单例。"""
    global _session_factory
    if _session_factory is None:
        _session_factory = _create_session_factory(get_engine())
    return _session_factory


async def get_db() -> AsyncGenerator[AsyncSession, None]:
    """FastAPI 依赖：提供 per-request 的数据库会话。"""
    factory = get_session_factory()
    async with factory() as session:
        try:
            yield session
            await session.commit()
        except Exception:
            await session.rollback()
            raise


def reset_engine() -> None:
    """重置全局引擎和会话工厂，用于测试场景。"""
    global _engine, _session_factory
    _engine = None
    _session_factory = None
