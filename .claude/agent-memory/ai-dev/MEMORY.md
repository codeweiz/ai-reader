# AI Dev 记忆

## 技术栈

- 运行时：DeerFlow harness（LangGraph 编排 + 中间件链 + MCP 工具生态）
- 代码位于 `app/backend/ai-agent/`
- 配置：config.yaml（DeerFlow 主配置）+ extensions_config.json（MCP + Skills）
- 环境变量前缀：`READER_AI_`

## 自定义工具

- `agent/tools/rag.py` — Qdrant RAG 检索
- `agent/tools/book_search.py` — 书源搜索代理
- `agent/tools/note_query.py` — 笔记/标注查询
- `agent/tools/profile_query.py` — 用户画像查询
- `agent/tools/vectorize.py` — 全书向量化触发

## Skills 清单

- translate — 即时释义（选中=展示）
- explain — 深度解读（全书 RAG + 书籍类型适配）
- post-reading — 读后陪伴（基于标注发起对话）
- knowledge — 知识沉淀（跨书关联 + 主题卡片）
- creation — 内容生产（素材检索 + 结构建议 + 平台适配）
- source-search — 书源搜索（遍历插件 + 质量比较）

## 自定义中间件

- EmotionMiddleware — 情感化语气注入
- ReaderContextMiddleware — 阅读上下文注入（当前书籍、章节、标注）
