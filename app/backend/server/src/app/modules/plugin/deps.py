"""插件模块依赖注入组装。"""

from fastapi import Depends
from sqlalchemy.ext.asyncio import AsyncSession

from app.common.db import get_db
from app.modules.plugin.repository import PluginRepository
from app.modules.plugin.service import PluginService


def get_plugin_service(
    session: AsyncSession = Depends(get_db),
) -> PluginService:
    """组装插件服务，注入仓储依赖。"""
    plugin_repo = PluginRepository(session)
    return PluginService(plugin_repo)
