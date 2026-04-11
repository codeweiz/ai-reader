"""笔记模块领域模型，定义 Note、Vocabulary 及其创建/更新模型。"""

import uuid
from datetime import datetime

from app.common.schemas import AppModel


class Note(AppModel):
    """笔记领域模型，表示用户对书籍内容的标注或笔记。"""

    id: uuid.UUID
    user_id: uuid.UUID
    book_id: uuid.UUID
    chapter_index: int | None
    content: str
    highlight: str | None
    position_start: float | None
    position_end: float | None
    note_type: str
    color: str | None
    created_at: datetime
    updated_at: datetime


class NoteCreate(AppModel):
    """笔记创建数据。"""

    book_id: uuid.UUID
    chapter_index: int | None = None
    content: str
    highlight: str | None = None
    position_start: float | None = None
    position_end: float | None = None
    note_type: str = "note"
    color: str | None = None


class NoteUpdate(AppModel):
    """笔记更新数据（仅允许修改内容和颜色）。"""

    content: str | None = None
    color: str | None = None


class Vocabulary(AppModel):
    """生词领域模型，表示用户收集的生词及复习状态。"""

    id: uuid.UUID
    user_id: uuid.UUID
    book_id: uuid.UUID
    word: str
    context_sentence: str | None
    chapter_index: int | None
    position: float | None
    definition: str | None
    phonetic: str | None
    part_of_speech: str | None
    mastery_level: str
    review_count: int
    next_review_at: datetime | None
    created_at: datetime
    updated_at: datetime


class VocabularyCreate(AppModel):
    """生词创建数据。"""

    book_id: uuid.UUID
    word: str
    context_sentence: str | None = None
    chapter_index: int | None = None
    position: float | None = None


class VocabularyUpdate(AppModel):
    """生词更新数据（释义、掌握程度、复习计划）。"""

    definition: str | None = None
    mastery_level: str | None = None
    review_count: int | None = None
    next_review_at: datetime | None = None
