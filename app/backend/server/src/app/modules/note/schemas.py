"""笔记模块请求/响应 DTO。"""

import uuid
from datetime import datetime

from pydantic import BaseModel


class CreateNoteRequest(BaseModel):
    """创建笔记请求。"""

    book_id: uuid.UUID
    chapter_index: int | None = None
    content: str
    highlight: str | None = None
    position_start: float | None = None
    position_end: float | None = None
    note_type: str = "note"
    color: str | None = None


class UpdateNoteRequest(BaseModel):
    """更新笔记请求。"""

    content: str | None = None
    color: str | None = None


class NoteResponse(BaseModel):
    """笔记响应。"""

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

    model_config = {"from_attributes": True}


class AddVocabularyRequest(BaseModel):
    """添加生词请求。"""

    book_id: uuid.UUID
    word: str
    context_sentence: str | None = None
    chapter_index: int | None = None
    position: float | None = None


class UpdateVocabularyRequest(BaseModel):
    """更新生词请求。"""

    definition: str | None = None
    mastery_level: str | None = None
    review_count: int | None = None
    next_review_at: datetime | None = None


class VocabularyResponse(BaseModel):
    """生词响应。"""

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

    model_config = {"from_attributes": True}
