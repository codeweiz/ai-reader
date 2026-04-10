# Glob: app/backend/ai-agent/**/*.py

## AI Agent 服务规范（基于 DeerFlow）

### 技术栈
- 运行时：DeerFlow harness（LangGraph + 中间件链 + MCP）
- LLM：Claude / DeepSeek / GPT（config.yaml 配置切换）
- 向量存储：Qdrant（异步客户端）
- 记忆：DeerFlow Memory（用户画像渐进式构建）
- 配置前缀：`READER_AI_`

### 目录结构
- app/backend/ai-agent/
  - config.yaml — DeerFlow 主配置（模型、工具、记忆、沙盒、摘要）
  - extensions_config.json — MCP 服务器 + Skills 启停状态
  - langgraph.json — LangGraph Server 入口点
  - src/agent/
    - tools/ — 自定义工具（`@tool` 装饰器，async）
      - rag.py — Qdrant RAG 检索
      - book_search.py — 书源搜索代理
      - note_query.py — 笔记/标注查询（调用后端 API）
      - profile_query.py — 用户画像查询
      - vectorize.py — 全书向量化触发
    - middlewares/ — 自定义中间件（继承 AgentMiddleware）
      - emotion.py — 情感化语气注入
      - reader_context.py — 阅读上下文注入（当前书籍/章节/标注）
    - memory/ — 记忆定制
      - reader_memory.py — 阅读画像 facts 类型扩展
  - src/skills/ — DeerFlow Skills（SKILL.md 自然语言方法论）
    - translate/SKILL.md — 即时释义（选中=展示，300ms 目标）
    - explain/SKILL.md — 深度解读（全书 RAG + 书籍类型适配）
    - post-reading/SKILL.md — 读后陪伴（基于标注发起对话）
    - knowledge/SKILL.md — 知识沉淀（跨书关联 + 主题卡片）
    - creation/SKILL.md — 内容生产（素材检索 + 结构建议 + 平台适配）
    - source-search/SKILL.md — 书源搜索（遍历插件 + 质量比较）

### 工具开发规范

```python
"""使用 @tool 装饰器，必须 async，在 config.yaml 注册。"""
from langchain_core.tools import tool

@tool
async def my_tool(param: str) -> str:
    """工具描述（会被注入到 LLM 的 tool 定义中）。

    Args:
        param: 参数说明
    """
    # 实现...
```

**工具注册**：
```yaml
# config.yaml
tools:
  - name: my_tool
    group: reader
    use: agent.tools.my_module:my_tool
    description: 工具描述
```

### Skill 编写规范

SKILL.md 是**自然语言方法论**，不写代码：
- 前置信息（frontmatter）：name, description, version
- 触发场景：什么时候使用这个 Skill
- 方法论：分步骤描述 AI 应该怎么做
- 语气模板：开头、过渡、结尾的温暖表达

### 中间件开发规范

继承 DeerFlow 的 `AgentMiddleware`，通过锚点装饰器控制顺序：
- `@Next(SandboxMiddleware)` — 在沙盒中间件之后
- `@Prev(ClarificationMiddleware)` — 在澄清中间件之前

### 记忆与画像

DeerFlow Memory 自动提取用户画像 facts：
- `preference`: 阅读偏好
- `skill_level`: 认知/英文水平
- `interest`: 兴趣主题
- `personality`: 性格偏好
- `habit`: 使用习惯

### 测试强制要求
- **任何工具或中间件的新增或修改都必须覆盖单元测试，没有通过完整测试不允许提交**
- 新增 @tool → 必须新增工具测试（验证输入/输出 Schema、异常处理、情感化错误信息）
- 新增中间件 → 必须新增中间件测试（验证 state 变换、前后钩子行为）
- 修改工具逻辑 → 必须更新测试断言
- 提交前执行 `make test`，全部通过才能提交

### 命名规范
- 工具函数：`{动作}_{对象}_tool`（如 `rag_search_tool`、`book_search_tool`）
- 中间件类：`{功能}Middleware`（如 `EmotionMiddleware`、`ReaderContextMiddleware`）
- Skill 目录：`kebab-case`（如 `post-reading`、`source-search`）
- 环境变量：`READER_AI_` 前缀（如 `READER_AI_QDRANT_URL`、`READER_AI_ANTHROPIC_API_KEY`）

### 禁止的反模式
- 禁止绕过 DeerFlow harness 直接构建 LangGraph Agent
- 禁止在工具中硬编码 API Key（通过 config.yaml `$ENV_VAR`）
- 禁止同步调用工具或 LLM（必须 async）
- 禁止 Skill 之间直接调用（通过 Lead Agent 路由）
- 禁止在 SKILL.md 中写 Python 代码（代码逻辑通过工具实现）
- 禁止在工具返回中使用冷冰冰的错误信息（情感化处理）
