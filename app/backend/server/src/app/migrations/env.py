"""Alembic 迁移环境配置，支持异步数据库连接。"""

import asyncio
from logging.config import fileConfig

from alembic import context
from sqlalchemy import pool
from sqlalchemy.ext.asyncio import async_engine_from_config

from app.common.db import Base
from app.core.config import get_settings

# 书籍领域
from app.modules.book.entity import BookEntity  # noqa: F401
from app.modules.book.entity_chapter import BookChapterEntity  # noqa: F401
from app.modules.book.entity_embedding import BookEmbeddingEntity  # noqa: F401

# 对话领域
from app.modules.conversation.entity import ConversationEntity  # noqa: F401
from app.modules.conversation.entity_message import MessageEntity  # noqa: F401

# 创作领域
from app.modules.creation.entity import CreationEntity  # noqa: F401
from app.modules.creation.entity_material import CreationMaterialEntity  # noqa: F401

# 知识领域
from app.modules.knowledge.entity import KnowledgeLinkEntity  # noqa: F401
from app.modules.knowledge.entity_theme_card import ThemeCardEntity  # noqa: F401
from app.modules.knowledge.entity_theme_card_item import ThemeCardItemEntity  # noqa: F401

# 笔记领域
from app.modules.note.entity import NoteEntity  # noqa: F401
from app.modules.note.entity_vocabulary import VocabularyEntity  # noqa: F401

# 插件领域
from app.modules.plugin.entity import PluginEntity  # noqa: F401

# 阅读领域
from app.modules.reading.entity import ReadingProgressEntity  # noqa: F401
from app.modules.reading.entity_bookmark import BookmarkEntity  # noqa: F401
from app.modules.reading.entity_stats import ReadingStatsEntity  # noqa: F401

# 导入所有 entity 模块，确保 Base.metadata 包含所有表定义
# 用户领域
from app.modules.user.entity import UserEntity  # noqa: F401
from app.modules.user.entity_profile import UserProfileEntity  # noqa: F401
from app.modules.user.entity_subscription import SubscriptionEntity  # noqa: F401

# Alembic Config 对象
config = context.config

# 配置日志
if config.config_file_name is not None:
    fileConfig(config.config_file_name)

# 设置目标 metadata
target_metadata = Base.metadata

# 从 Settings 读取数据库 URL
settings = get_settings()
config.set_main_option("sqlalchemy.url", settings.DATABASE_URL)


def run_migrations_offline() -> None:
    """离线模式运行迁移（生成 SQL 脚本）。"""
    url = config.get_main_option("sqlalchemy.url")
    context.configure(
        url=url,
        target_metadata=target_metadata,
        literal_binds=True,
        dialect_opts={"paramstyle": "named"},
    )

    with context.begin_transaction():
        context.run_migrations()


def do_run_migrations(connection) -> None:
    """在连接上下文中执行迁移。"""
    context.configure(connection=connection, target_metadata=target_metadata)

    with context.begin_transaction():
        context.run_migrations()


async def run_async_migrations() -> None:
    """异步模式运行迁移。"""
    connectable = async_engine_from_config(
        config.get_section(config.config_ini_section, {}),
        prefix="sqlalchemy.",
        poolclass=pool.NullPool,
    )

    async with connectable.connect() as connection:
        await connection.run_sync(do_run_migrations)

    await connectable.dispose()


def run_migrations_online() -> None:
    """在线模式运行迁移（连接真实数据库）。"""
    asyncio.run(run_async_migrations())


if context.is_offline_mode():
    run_migrations_offline()
else:
    run_migrations_online()
