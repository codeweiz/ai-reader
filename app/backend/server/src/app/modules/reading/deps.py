"""阅读模块依赖注入组装。"""

from fastapi import Depends
from sqlalchemy.ext.asyncio import AsyncSession

from app.common.db import get_db
from app.modules.reading.repository import (
    BookmarkRepository,
    ReadingProgressRepository,
    ReadingStatsRepository,
)
from app.modules.reading.service import ReadingService


def get_reading_service(
    session: AsyncSession = Depends(get_db),
) -> ReadingService:
    """组装阅读服务，注入所有仓储依赖。"""
    progress_repo = ReadingProgressRepository(session)
    bookmark_repo = BookmarkRepository(session)
    stats_repo = ReadingStatsRepository(session)
    return ReadingService(progress_repo, bookmark_repo, stats_repo)
