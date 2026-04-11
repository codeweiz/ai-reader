"""健康检查端点。"""

from fastapi import APIRouter

router = APIRouter(tags=["health"])


@router.get("/health")
async def health_check() -> dict[str, str]:
    """健康检查，返回服务状态。"""
    return {"status": "healthy", "service": "ai-reader-api"}
