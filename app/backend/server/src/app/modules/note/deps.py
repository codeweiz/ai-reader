"""笔记模块依赖注入组装。"""

from fastapi import Depends
from sqlalchemy.ext.asyncio import AsyncSession

from app.common.db import get_db
from app.modules.note.repository import NoteRepository, VocabularyRepository
from app.modules.note.service import NoteService


def get_note_service(
    session: AsyncSession = Depends(get_db),
) -> NoteService:
    """组装笔记服务，注入仓储依赖。"""
    note_repo = NoteRepository(session)
    vocab_repo = VocabularyRepository(session)
    return NoteService(note_repo, vocab_repo)
