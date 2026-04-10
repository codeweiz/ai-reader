---
name: ai-patterns
description: 基于 DeerFlow harness 的 AI Agent 开发模式模板，包含 Agent 配置、工具定义、Skill 编写、RAG 管线示例
user-invocable: false
---

# AI Agent 开发模式（基于 DeerFlow）

AI-Reader 的 AI Agent 层采用 [DeerFlow](https://github.com/nicepkg/deer-flow) harness 作为运行时，基于 LangGraph 编排 + 中间件链 + MCP 工具生态。

## 架构概览

```
┌─ ai-reader-agent 容器 ────────────────────────────────────────┐
│  DeerFlow Harness                                              │
│  ├── LangGraph Server (:8001)                                  │
│  │   └── Lead Agent                                            │
│  │       ├── 中间件链（沙盒、记忆、摘要、守卫...）              │
│  │       ├── 工具（RAG 检索、书源搜索、笔记查询...）           │
│  │       └── 子 Agent（翻译、解读、对话、创作...）             │
│  ├── Gateway API (:8002)                                       │
│  │   └── 模型/技能/记忆/上传 管理                              │
│  └── Skills（领域技能定义）                                     │
│      ├── translate/     即时释义                                │
│      ├── explain/       深度解读                                │
│      ├── post-reading/  读后陪伴                                │
│      ├── knowledge/     知识沉淀                                │
│      ├── creation/      内容生产                                │
│      └── source-search/ 书源搜索                                │
└────────────────────────────────────────────────────────────────┘
```

## 核心概念映射

| DeerFlow 概念 | AI-Reader 对应 | 说明 |
|---------------|---------------|------|
| **Lead Agent** | AI 对话入口 | 统一指令路由，决定调用哪个 Skill/Tool |
| **Skills** | 领域能力 | 即时释义、深度解读、读后陪伴、知识沉淀、内容生产、书源搜索 |
| **Tools** | 原子操作 | RAG 检索、书源 API、笔记查询、画像查询、向量化 |
| **MCP Servers** | 外部能力 | 可扩展接入翻译 API、TTS 服务、第三方书源等 |
| **Memory** | 用户画像 | 阅读偏好、认知水平、英文水平、兴趣主题、性格偏好 |
| **Middleware** | 横切关注点 | 情感化语气注入、用户画像上下文、离线降级处理 |
| **Sandbox** | 代码/插件执行 | 书源插件沙盒运行、内容格式转换 |

## 项目结构

```
app/backend/ai-agent/
├── config.yaml                    # DeerFlow 主配置
├── extensions_config.json         # MCP 服务器 + Skills 状态
├── langgraph.json                 # LangGraph Server 入口
├── src/
│   ├── agent/
│   │   ├── tools/                 # 自定义工具
│   │   │   ├── rag.py             # RAG 检索（Qdrant）
│   │   │   ├── book_search.py     # 书源搜索代理
│   │   │   ├── note_query.py      # 笔记/标注查询
│   │   │   ├── profile_query.py   # 用户画像查询
│   │   │   └── vectorize.py       # 全书向量化触发
│   │   ├── middlewares/           # 自定义中间件
│   │   │   ├── emotion.py         # 情感化语气注入
│   │   │   └── reader_context.py  # 阅读上下文注入（当前书籍、章节、标注）
│   │   └── memory/                # 记忆定制
│   │       └── reader_memory.py   # 基于 DeerFlow Memory 扩展的阅读画像
│   └── skills/                    # DeerFlow Skills
│       ├── translate/SKILL.md     # 即时释义
│       ├── explain/SKILL.md       # 深度解读
│       ├── post-reading/SKILL.md  # 读后陪伴
│       ├── knowledge/SKILL.md     # 知识沉淀
│       ├── creation/SKILL.md      # 内容生产
│       └── source-search/SKILL.md # 书源搜索
└── tests/
```

## config.yaml 配置示例

```yaml
config_version: 3

models:
  - name: claude-sonnet
    display_name: Claude Sonnet
    use: langchain_anthropic:ChatAnthropic
    model: claude-sonnet-4-20250514
    api_key: $READER_AI_ANTHROPIC_API_KEY
    max_tokens: 4096
    temperature: 0.7
    supports_thinking: true
    supports_vision: false

  - name: deepseek-v3
    display_name: DeepSeek V3 (备用)
    use: deerflow.models.patched_deepseek:PatchedChatDeepSeek
    model: deepseek-chat
    api_key: $READER_AI_DEEPSEEK_API_KEY
    api_base: https://api.deepseek.com/v1
    supports_thinking: true

tools:
  # RAG 检索
  - name: rag_search
    group: reader
    use: agent.tools.rag:rag_search_tool
    description: 从全书向量索引中检索与查询最相关的段落

  # 书源搜索
  - name: book_search
    group: reader
    use: agent.tools.book_search:book_search_tool
    description: 通过已启用的书源插件搜索书籍

  # 笔记查询
  - name: note_query
    group: reader
    use: agent.tools.note_query:note_query_tool
    description: 查询用户的笔记、标注和生词本

  # 用户画像
  - name: profile_query
    group: reader
    use: agent.tools.profile_query:profile_query_tool
    description: 查询用户的阅读画像（偏好、水平、兴趣）

  # Web 搜索（用于书籍元数据、作者信息等）
  - name: web_search
    group: web
    use: deerflow.community.ddg_search.tools:web_search_tool
    max_results: 5

tool_groups:
  - name: reader
  - name: web

skills:
  path: src/skills
  container_path: /mnt/skills

memory:
  enabled: true
  storage_path: reader_memory.json
  debounce_seconds: 30
  max_facts: 200
  fact_confidence_threshold: 0.7

sandbox:
  use: deerflow.sandbox.local:LocalSandboxProvider

checkpointer:
  type: sqlite
  connection_string: checkpoints.db

summarization:
  enabled: true
  trigger:
    - type: tokens
      value: 15000
  keep:
    type: messages
    value: 10
```

## 自定义工具开发

```python
"""RAG 检索工具 — 从 Qdrant 向量数据库检索书籍上下文。"""
from langchain_core.tools import tool
from qdrant_client import AsyncQdrantClient

from agent.core.config import settings


@tool
async def rag_search_tool(
    book_id: str,
    query: str,
    chapter_index: int | None = None,
    top_k: int = 5,
) -> str:
    """从全书向量索引中检索与查询最相关的段落。

    Args:
        book_id: 书籍 ID
        query: 查询文本（用户选中的文本或问题）
        chapter_index: 可选，限定章节范围
        top_k: 返回最相关的段落数量
    """
    client = AsyncQdrantClient(url=settings.qdrant_url)

    filter_conditions = {"book_id": book_id}
    if chapter_index is not None:
        filter_conditions["chapter_index"] = chapter_index

    results = await client.search(
        collection_name="book_chunks",
        query_text=query,
        query_filter=filter_conditions,
        limit=top_k,
    )

    if not results:
        return "未找到相关段落。这本书可能还在索引中，别急，很快就好。"

    return "\n\n---\n\n".join([
        f"[第{hit.payload.get('chapter_index', '?')}章] {hit.payload['text']}"
        for hit in results
    ])
```

## Skill 编写（SKILL.md）

```markdown
---
name: explain
description: 当用户选中文本请求深度解读时使用。基于全书 RAG 语境，适配书籍类型。
version: 1.0
---

# 深度解读

## 触发场景
用户在阅读器中选中文本并呼出 AI 深度解读面板。

## 方法论

### 1. 获取上下文
调用 `rag_search` 工具，传入 book_id + selected_text + chapter_index，检索全书相关段落。

### 2. 判断书籍类型
根据书籍元数据判断类型，调整解读角度：
- 技术书 → 概念原理、实际应用场景、代码示例
- 方法论 → 核心论点、与其他理论的关系、实践建议
- 文学 → 修辞手法、人物塑造、隐喻含义、时代背景
- 小说 → 剧情逻辑、人物关系、伏笔分析

### 3. 检查跨书关联
调用 `note_query` 工具，搜索用户在其他书籍中的相关标注。
如果发现关联，自然地提到："你在《XX》中也标注过类似的观点"。

### 4. 生成解读
用温暖的语气输出解读结果：
- 不说教，不居高临下
- 像朋友间的讨论
- 如果内容确实复杂，承认"这段确实不好理解"

## 语气模板
- 开头："让我帮你看看这段..."
- 关联时："有意思，你在《{书名}》里也关注过..."
- 结尾："想继续聊这个话题吗？"
```

## 自定义中间件（情感化语气注入）

```python
"""情感化语气注入中间件 — 确保 AI 回复始终温暖自然。"""
from deerflow.agents.middlewares.base import AgentMiddleware


class EmotionMiddleware(AgentMiddleware):
    """在系统提示中注入情感化语气要求。"""

    async def on_before_model(self, state, config):
        """在模型调用前注入情感上下文。"""
        # 从 Memory 中读取用户性格偏好
        # 注入到系统提示中
        return state

    async def on_after_tool(self, state, config, tool_name, tool_result):
        """工具调用失败时替换为情感化错误信息。"""
        if "error" in tool_result.lower():
            replacements = {
                "timeout": "AI 走神了，马上回来",
                "not found": "没找到呢，换个方式试试？",
                "connection": "网络有点不稳定，安静地读，AI 回来后会跟上",
            }
            for key, msg in replacements.items():
                if key in tool_result.lower():
                    return msg
        return tool_result
```

## Memory 与用户画像

DeerFlow 的 Memory 系统直接用于用户画像的渐进式构建：

```yaml
# memory 配置
memory:
  enabled: true
  storage_path: reader_memory.json
  max_facts: 200               # 阅读画像维度多，需要更大容量
  fact_confidence_threshold: 0.7
```

Memory 自动提取的 facts 类型：
- `preference`: 阅读偏好（"用户偏好技术书和方法论"）
- `skill_level`: 认知/英文水平（"用户英文水平中等，需要翻译辅助"）
- `interest`: 兴趣主题（"用户关注系统思维和认知科学"）
- `personality`: 性格偏好（"用户喜欢直接了当的交流风格"）
- `habit`: 使用习惯（"用户习惯晚上 10 点后阅读"）

## Gotchas（Claude 常犯错误）

- **不用 DeerFlow 的 @tool 装饰器**：自定义工具必须用 `@tool` 装饰器（来自 langchain_core.tools），确保被 LangGraph 识别
- **工具函数不是 async**：所有涉及网络/数据库的工具必须是 `async def`
- **Skill 中写代码**：SKILL.md 是自然语言方法论，不要写 Python 代码。代码逻辑通过工具实现
- **忘记工具注册**：新工具必须在 `config.yaml` 的 `tools` 列表中注册
- **硬编码 Prompt**：系统提示通过 DeerFlow 的 `apply_prompt_template()` 自动组装，不要手动拼接
- **忘记情感化语气**：所有面向用户的输出必须温暖自然，包括工具返回的错误信息
- **Memory 不是数据库**：Memory 存储画像级 facts，不要把具体笔记内容存进 Memory

## 禁止事项

- 禁止绕过 DeerFlow harness 直接构建 LangGraph Agent（使用框架提供的中间件、工具注册、Memory 能力）
- 禁止在工具中硬编码 LLM API Key，通过 config.yaml 的 `$ENV_VAR` 注入
- 禁止同步调用工具（必须 async）
- 禁止 Skill 之间直接调用，通过 Lead Agent 路由
- 禁止忽略工具调用的错误处理和超时设置
- 禁止在工具返回中使用冷冰冰的错误信息
