"""创作模块依赖注入组装。"""

from fastapi import Depends
from sqlalchemy.ext.asyncio import AsyncSession

from app.common.db import get_db
from app.modules.creation.repository import CreationMaterialRepository, CreationRepository
from app.modules.creation.service import CreationService


def get_creation_service(
    session: AsyncSession = Depends(get_db),
) -> CreationService:
    """组装创作服务，注入仓储依赖。"""
    creation_repo = CreationRepository(session)
    material_repo = CreationMaterialRepository(session)
    return CreationService(creation_repo, material_repo)
