"""FastAPI 应用入口，注册路由、中间件和异常处理器。"""

from fastapi import FastAPI
from fastapi.middleware.cors import CORSMiddleware
from fastapi.responses import JSONResponse

from app.core.config import get_settings
from app.core.exceptions import AppError
from app.health import router as health_router
from app.modules.book.routes import router as book_router
from app.modules.conversation.routes import router as conversation_router
from app.modules.creation.routes import router as creation_router
from app.modules.knowledge.routes import router as knowledge_router
from app.modules.note.routes import router as note_router
from app.modules.plugin.routes import router as plugin_router
from app.modules.reading.routes import router as reading_router
from app.modules.sync.routes import router as sync_router
from app.modules.user.routes import router as user_router


def create_app() -> FastAPI:
    """创建并配置 FastAPI 应用实例。"""
    settings = get_settings()

    application = FastAPI(
        title="AI-Reader API",
        description="AI-Reader 后端服务 — AI 能力与云端数据同步",
        version="0.1.0",
        debug=settings.DEBUG,
    )

    # 注册异常处理器
    _register_exception_handlers(application)

    # 注册中间件
    _register_middlewares(application)

    # 挂载路由
    application.include_router(health_router)
    application.include_router(book_router)
    application.include_router(conversation_router)
    application.include_router(creation_router)
    application.include_router(knowledge_router)
    application.include_router(note_router)
    application.include_router(plugin_router)
    application.include_router(reading_router)
    application.include_router(sync_router)
    application.include_router(user_router)

    return application


def _register_exception_handlers(application: FastAPI) -> None:
    """注册全局异常处理器。"""

    @application.exception_handler(AppError)
    async def app_error_handler(_request, exc: AppError) -> JSONResponse:
        """将 AppError 转换为标准 JSON 响应。"""
        return JSONResponse(
            status_code=exc.status_code,
            content={
                "error_code": exc.error_code,
                "message": exc.message,
            },
        )


def _register_middlewares(application: FastAPI) -> None:
    """注册全局中间件。"""
    application.add_middleware(
        CORSMiddleware,
        allow_origins=["*"],  # 生产环境应限制具体域名
        allow_credentials=True,
        allow_methods=["*"],
        allow_headers=["*"],
    )


# 创建全局 app 实例
app = create_app()
