"""用户模块依赖注入组装。"""

from fastapi import Depends
from sqlalchemy.ext.asyncio import AsyncSession

from app.common.db import get_db
from app.modules.user.repository import UserProfileRepository, UserRepository
from app.modules.user.service import UserService


def get_user_service(
    session: AsyncSession = Depends(get_db),
) -> UserService:
    """组装用户服务，注入仓储依赖。"""
    user_repo = UserRepository(session)
    profile_repo = UserProfileRepository(session)
    return UserService(user_repo, profile_repo)
