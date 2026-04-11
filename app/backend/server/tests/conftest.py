"""测试全局 fixtures，提供异步数据库会话、HTTP 测试客户端和事件总线。"""

from collections.abc import AsyncGenerator

import pytest
from httpx import ASGITransport, AsyncClient
from sqlalchemy.ext.asyncio import AsyncSession, async_sessionmaker, create_async_engine
from sqlalchemy.pool import NullPool

from app.common.db import Base, get_db
from app.common.events import EventBus, reset_event_bus
from app.core.config import Settings
from app.main import app


def get_test_settings() -> Settings:
    """获取测试环境配置。

    优先使用 READER_TEST_DATABASE_URL 环境变量，
    否则回退到指向 ai_reader_test 数据库的默认值。
    """
    import os

    database_url = os.environ.get(
        "READER_TEST_DATABASE_URL",
        "postgresql+asyncpg://postgres:postgres@localhost:5432/ai_reader_test",
    )
    return Settings(DATABASE_URL=database_url)


# 测试用数据库引擎
_test_settings = get_test_settings()
_test_engine = create_async_engine(_test_settings.DATABASE_URL, echo=False, poolclass=NullPool)
_test_session_factory = async_sessionmaker(
    _test_engine,
    class_=AsyncSession,
    expire_on_commit=False,
)


@pytest.fixture(scope="session")
async def setup_database() -> AsyncGenerator[None, None]:
    """会话级 fixture：创建所有表，测试完成后销毁。"""
    async with _test_engine.begin() as conn:
        await conn.run_sync(Base.metadata.create_all)
    yield
    async with _test_engine.begin() as conn:
        await conn.run_sync(Base.metadata.drop_all)
    await _test_engine.dispose()


@pytest.fixture
async def async_session(setup_database) -> AsyncGenerator[AsyncSession, None]:
    """每个测试用例独立的数据库会话，测试结束后回滚保持清洁。

    使用 autobegin 模式，与 Repository 的 flush() 调用兼容。
    """
    async with _test_session_factory() as session:
        yield session
        await session.rollback()


@pytest.fixture
async def client(async_session: AsyncSession) -> AsyncGenerator[AsyncClient, None]:
    """HTTP 测试客户端，覆盖数据库依赖指向测试数据库。"""

    async def _override_get_db() -> AsyncGenerator[AsyncSession, None]:
        yield async_session

    app.dependency_overrides[get_db] = _override_get_db

    transport = ASGITransport(app=app)
    async with AsyncClient(transport=transport, base_url="http://test") as ac:
        yield ac

    app.dependency_overrides.clear()


@pytest.fixture
def event_bus() -> EventBus:
    """每个测试用例独立的事件总线，测试结束后重置全局单例。"""
    reset_event_bus()
    bus = EventBus()
    yield bus
    reset_event_bus()
