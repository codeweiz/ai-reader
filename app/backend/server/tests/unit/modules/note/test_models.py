"""笔记模块领域模型测试。"""

import uuid
from datetime import datetime, timezone

from app.modules.note.models import (
    Note,
    NoteCreate,
    NoteUpdate,
    Vocabulary,
    VocabularyCreate,
    VocabularyUpdate,
)


class TestNote:
    """验证 Note 领域模型。"""

    def test_note_from_dict(self) -> None:
        """Note 应能从字典构造。"""
        now = datetime.now(timezone.utc)
        data = {
            "id": uuid.uuid4(),
            "user_id": uuid.uuid4(),
            "book_id": uuid.uuid4(),
            "chapter_index": 3,
            "content": "这是一段笔记",
            "highlight": "被标注的文本",
            "position_start": 0.15,
            "position_end": 0.25,
            "note_type": "note",
            "color": "#FFD700",
            "created_at": now,
            "updated_at": now,
        }
        note = Note(**data)
        assert note.content == "这是一段笔记"
        assert note.highlight == "被标注的文本"
        assert note.note_type == "note"
        assert note.chapter_index == 3

    def test_note_nullable_fields(self) -> None:
        """Note 的可选字段应接受 None。"""
        now = datetime.now(timezone.utc)
        note = Note(
            id=uuid.uuid4(),
            user_id=uuid.uuid4(),
            book_id=uuid.uuid4(),
            chapter_index=None,
            content="笔记内容",
            highlight=None,
            position_start=None,
            position_end=None,
            note_type="highlight",
            color=None,
            created_at=now,
            updated_at=now,
        )
        assert note.chapter_index is None
        assert note.highlight is None
        assert note.position_start is None
        assert note.color is None


class TestNoteCreate:
    """验证 NoteCreate 模型。"""

    def test_minimal_creation(self) -> None:
        """仅提供必需字段应能创建。"""
        data = NoteCreate(
            book_id=uuid.uuid4(),
            content="最小笔记",
        )
        assert data.content == "最小笔记"
        assert data.note_type == "note"
        assert data.color is None
        assert data.chapter_index is None

    def test_full_creation(self) -> None:
        """提供所有字段应能创建。"""
        data = NoteCreate(
            book_id=uuid.uuid4(),
            chapter_index=5,
            content="完整笔记",
            highlight="高亮文本",
            position_start=0.1,
            position_end=0.2,
            note_type="highlight",
            color="#FF0000",
        )
        assert data.chapter_index == 5
        assert data.note_type == "highlight"
        assert data.color == "#FF0000"


class TestNoteUpdate:
    """验证 NoteUpdate 模型。"""

    def test_partial_update(self) -> None:
        """NoteUpdate 应支持部分更新。"""
        data = NoteUpdate(content="新内容")
        dumped = data.model_dump(exclude_unset=True)
        assert "content" in dumped
        assert "color" not in dumped

    def test_empty_update(self) -> None:
        """不设置任何字段时 exclude_unset 应为空。"""
        data = NoteUpdate()
        dumped = data.model_dump(exclude_unset=True)
        assert len(dumped) == 0


class TestVocabulary:
    """验证 Vocabulary 领域模型。"""

    def test_vocabulary_from_dict(self) -> None:
        """Vocabulary 应能从字典构造。"""
        now = datetime.now(timezone.utc)
        data = {
            "id": uuid.uuid4(),
            "user_id": uuid.uuid4(),
            "book_id": uuid.uuid4(),
            "word": "serendipity",
            "context_sentence": "A happy serendipity.",
            "chapter_index": 2,
            "position": 0.35,
            "definition": "意外发现珍奇事物的能力",
            "phonetic": "/ˌserənˈdɪpəti/",
            "part_of_speech": "noun",
            "mastery_level": "new",
            "review_count": 0,
            "next_review_at": None,
            "created_at": now,
            "updated_at": now,
        }
        vocab = Vocabulary(**data)
        assert vocab.word == "serendipity"
        assert vocab.mastery_level == "new"
        assert vocab.review_count == 0

    def test_vocabulary_nullable_fields(self) -> None:
        """Vocabulary 的可选字段应接受 None。"""
        now = datetime.now(timezone.utc)
        vocab = Vocabulary(
            id=uuid.uuid4(),
            user_id=uuid.uuid4(),
            book_id=uuid.uuid4(),
            word="test",
            context_sentence=None,
            chapter_index=None,
            position=None,
            definition=None,
            phonetic=None,
            part_of_speech=None,
            mastery_level="new",
            review_count=0,
            next_review_at=None,
            created_at=now,
            updated_at=now,
        )
        assert vocab.context_sentence is None
        assert vocab.definition is None
        assert vocab.phonetic is None


class TestVocabularyCreate:
    """验证 VocabularyCreate 模型。"""

    def test_minimal_creation(self) -> None:
        """仅提供必需字段应能创建。"""
        data = VocabularyCreate(
            book_id=uuid.uuid4(),
            word="ephemeral",
        )
        assert data.word == "ephemeral"
        assert data.context_sentence is None
        assert data.chapter_index is None

    def test_full_creation(self) -> None:
        """提供所有字段应能创建。"""
        data = VocabularyCreate(
            book_id=uuid.uuid4(),
            word="ephemeral",
            context_sentence="The ephemeral beauty of cherry blossoms.",
            chapter_index=1,
            position=0.5,
        )
        assert data.context_sentence is not None
        assert data.chapter_index == 1


class TestVocabularyUpdate:
    """验证 VocabularyUpdate 模型。"""

    def test_partial_update(self) -> None:
        """VocabularyUpdate 应支持部分更新。"""
        data = VocabularyUpdate(mastery_level="known")
        dumped = data.model_dump(exclude_unset=True)
        assert "mastery_level" in dumped
        assert "definition" not in dumped

    def test_empty_update(self) -> None:
        """不设置任何字段时 exclude_unset 应为空。"""
        data = VocabularyUpdate()
        dumped = data.model_dump(exclude_unset=True)
        assert len(dumped) == 0
