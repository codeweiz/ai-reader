# AI-Reader 后端服务 Dockerfile
FROM python:3.12-slim

# 使用阿里云镜像源
RUN pip config set global.index-url https://mirrors.aliyun.com/pypi/simple/ \
    && pip config set global.trusted-host mirrors.aliyun.com

# 安装系统依赖（curl 用于健康检查）
RUN apt-get update && apt-get install -y --no-install-recommends curl \
    && rm -rf /var/lib/apt/lists/*

# 安装 uv
RUN pip install uv

WORKDIR /app

# 复制依赖文件并安装
COPY pyproject.toml .
RUN uv sync --no-dev --index-url https://mirrors.aliyun.com/pypi/simple/

# 复制源码和迁移配置
COPY src/ src/
COPY alembic.ini .

EXPOSE 8000

# 启动命令：先执行迁移，再启动服务
CMD ["sh", "-c", "uv run alembic upgrade head && uv run uvicorn app.main:app --host 0.0.0.0 --port 8000"]
