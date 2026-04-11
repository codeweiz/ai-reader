"""全局配置模块，基于 Pydantic Settings 从环境变量读取配置。"""

from pydantic_settings import BaseSettings


class Settings(BaseSettings):
    """应用全局配置，所有环境变量使用 READER_ 前缀。"""

    # 应用
    APP_NAME: str = "AI-Reader"
    DEBUG: bool = False

    # 数据库
    DATABASE_URL: str = "postgresql+asyncpg://postgres:postgres@localhost:5432/ai_reader"
    DATABASE_ECHO: bool = False

    # Redis
    REDIS_URL: str = "redis://localhost:6379/0"

    # 认证
    SECRET_KEY: str = "change-me-in-production"
    ACCESS_TOKEN_EXPIRE_MINUTES: int = 30

    # AI Agent
    AI_AGENT_URL: str = "http://localhost:8001"

    # 存储
    STORAGE_TYPE: str = "local"  # local | s3
    STORAGE_LOCAL_PATH: str = "./data/storage"
    S3_ENDPOINT: str = ""
    S3_ACCESS_KEY: str = ""
    S3_SECRET_KEY: str = ""
    S3_BUCKET: str = "ai-reader"

    model_config = {"env_prefix": "READER_"}


def get_settings() -> Settings:
    """获取全局配置单例。"""
    return Settings()
