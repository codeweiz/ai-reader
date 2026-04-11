"""创建全部业务表

Revision ID: 353ac8cb70a4
Revises:
Create Date: 2026-04-11 02:43:28.203188+00:00
"""

from collections.abc import Sequence

import sqlalchemy as sa
from alembic import op
from sqlalchemy.dialects import postgresql

# revision identifiers, used by Alembic.
revision: str = '353ac8cb70a4'
down_revision: str | None = None
branch_labels: str | Sequence[str] | None = None
depends_on: str | Sequence[str] | None = None


def upgrade() -> None:
    """创建所有 19 张业务表。"""
    _now = sa.text('now()')
    _tz = sa.DateTime(timezone=True)

    # === 用户领域 ===
    op.create_table(
        'users',
        sa.Column('email', sa.String(255), nullable=False),
        sa.Column('hashed_password', sa.String(255), nullable=False),
        sa.Column('nickname', sa.String(100), nullable=True),
        sa.Column('avatar_url', sa.String(500), nullable=True),
        sa.Column('id', postgresql.UUID(as_uuid=True), nullable=False),
        sa.Column('created_at', _tz, server_default=_now, nullable=False),
        sa.Column('updated_at', _tz, server_default=_now, nullable=False),
        sa.PrimaryKeyConstraint('id'),
    )
    op.create_index('ix_users_email', 'users', ['email'], unique=True)

    op.create_table(
        'user_profiles',
        sa.Column('user_id', postgresql.UUID(as_uuid=True), nullable=False),
        sa.Column('reading_preference', sa.Text(), nullable=True),
        sa.Column('cognitive_level', sa.String(20), nullable=True),
        sa.Column('english_level', sa.String(20), nullable=True),
        sa.Column('interests', sa.Text(), nullable=True),
        sa.Column('personality_traits', sa.Text(), nullable=True),
        sa.Column('ai_summary', sa.Text(), nullable=True),
        sa.Column('id', postgresql.UUID(as_uuid=True), nullable=False),
        sa.Column('created_at', _tz, server_default=_now, nullable=False),
        sa.Column('updated_at', _tz, server_default=_now, nullable=False),
        sa.PrimaryKeyConstraint('id'),
    )
    op.create_index('ix_user_profiles_user_id', 'user_profiles', ['user_id'], unique=True)

    op.create_table(
        'subscriptions',
        sa.Column('user_id', postgresql.UUID(as_uuid=True), nullable=False),
        sa.Column('tier', sa.String(20), nullable=False),
        sa.Column('status', sa.String(20), nullable=False),
        sa.Column('started_at', _tz, nullable=False),
        sa.Column('expires_at', _tz, nullable=True),
        sa.Column('id', postgresql.UUID(as_uuid=True), nullable=False),
        sa.Column('created_at', _tz, server_default=_now, nullable=False),
        sa.Column('updated_at', _tz, server_default=_now, nullable=False),
        sa.PrimaryKeyConstraint('id'),
    )
    op.create_index('ix_subscriptions_user_id', 'subscriptions', ['user_id'])

    # === 书籍领域 ===
    op.create_table(
        'books',
        sa.Column('title', sa.String(500), nullable=False),
        sa.Column('author', sa.String(255), nullable=True),
        sa.Column('cover_url', sa.String(500), nullable=True),
        sa.Column('format', sa.String(20), nullable=False),
        sa.Column('language', sa.String(10), nullable=True),
        sa.Column('category', sa.String(100), nullable=True),
        sa.Column('description', sa.Text(), nullable=True),
        sa.Column('publisher', sa.String(255), nullable=True),
        sa.Column('isbn', sa.String(20), nullable=True),
        sa.Column('published_date', sa.String(20), nullable=True),
        sa.Column('total_chapters', sa.Integer(), nullable=False, server_default='0'),
        sa.Column('file_path', sa.String(1000), nullable=True),
        sa.Column('file_size', sa.BigInteger(), nullable=False, server_default='0'),
        sa.Column('ai_index_status', sa.String(20), nullable=False, server_default='pending'),
        sa.Column('owner_id', postgresql.UUID(as_uuid=True), nullable=False),
        sa.Column('id', postgresql.UUID(as_uuid=True), nullable=False),
        sa.Column('created_at', _tz, server_default=_now, nullable=False),
        sa.Column('updated_at', _tz, server_default=_now, nullable=False),
        sa.Column('deleted_at', _tz, nullable=True),
        sa.PrimaryKeyConstraint('id'),
    )
    op.create_index('ix_books_title', 'books', ['title'])
    op.create_index('ix_books_author', 'books', ['author'])
    op.create_index('ix_books_owner_id', 'books', ['owner_id'])

    op.create_table(
        'book_chapters',
        sa.Column('book_id', postgresql.UUID(as_uuid=True), nullable=False),
        sa.Column('parent_id', postgresql.UUID(as_uuid=True), nullable=True),
        sa.Column('chapter_index', sa.Integer(), nullable=False),
        sa.Column('depth', sa.Integer(), nullable=False, server_default='0'),
        sa.Column('title', sa.String(500), nullable=False),
        sa.Column('word_count', sa.Integer(), nullable=False, server_default='0'),
        sa.Column('content_ref', sa.String(1000), nullable=True),
        sa.Column('id', postgresql.UUID(as_uuid=True), nullable=False),
        sa.Column('created_at', _tz, server_default=_now, nullable=False),
        sa.Column('updated_at', _tz, server_default=_now, nullable=False),
        sa.PrimaryKeyConstraint('id'),
    )
    op.create_index('ix_book_chapters_book_id', 'book_chapters', ['book_id'])

    op.create_table(
        'book_embeddings',
        sa.Column('book_id', postgresql.UUID(as_uuid=True), nullable=False),
        sa.Column('qdrant_collection', sa.String(255), nullable=False),
        sa.Column('model_name', sa.String(100), nullable=False),
        sa.Column('chunk_count', sa.Integer(), nullable=False, server_default='0'),
        sa.Column('status', sa.String(20), nullable=False, server_default='pending'),
        sa.Column('error_message', sa.Text(), nullable=True),
        sa.Column('id', postgresql.UUID(as_uuid=True), nullable=False),
        sa.Column('created_at', _tz, server_default=_now, nullable=False),
        sa.Column('updated_at', _tz, server_default=_now, nullable=False),
        sa.PrimaryKeyConstraint('id'),
    )
    op.create_index('ix_book_embeddings_book_id', 'book_embeddings', ['book_id'], unique=True)

    # === 阅读领域 ===
    op.create_table(
        'reading_progress',
        sa.Column('user_id', postgresql.UUID(as_uuid=True), nullable=False),
        sa.Column('book_id', postgresql.UUID(as_uuid=True), nullable=False),
        sa.Column('current_chapter', sa.Integer(), nullable=False, server_default='0'),
        sa.Column('current_position', sa.Float(), nullable=False, server_default='0.0'),
        sa.Column('total_reading_seconds', sa.Integer(), nullable=False, server_default='0'),
        sa.Column('last_read_at', _tz, nullable=False),
        sa.Column('id', postgresql.UUID(as_uuid=True), nullable=False),
        sa.Column('created_at', _tz, server_default=_now, nullable=False),
        sa.Column('updated_at', _tz, server_default=_now, nullable=False),
        sa.Column('deleted_at', _tz, nullable=True),
        sa.PrimaryKeyConstraint('id'),
        sa.UniqueConstraint('user_id', 'book_id', name='uq_reading_progress_user_book'),
    )
    op.create_index('ix_reading_progress_user_id', 'reading_progress', ['user_id'])
    op.create_index('ix_reading_progress_book_id', 'reading_progress', ['book_id'])

    op.create_table(
        'bookmarks',
        sa.Column('user_id', postgresql.UUID(as_uuid=True), nullable=False),
        sa.Column('book_id', postgresql.UUID(as_uuid=True), nullable=False),
        sa.Column('chapter_index', sa.Integer(), nullable=True),
        sa.Column('position', sa.Float(), nullable=False),
        sa.Column('title', sa.String(255), nullable=True),
        sa.Column('color', sa.String(20), nullable=True),
        sa.Column('id', postgresql.UUID(as_uuid=True), nullable=False),
        sa.Column('created_at', _tz, server_default=_now, nullable=False),
        sa.Column('updated_at', _tz, server_default=_now, nullable=False),
        sa.Column('deleted_at', _tz, nullable=True),
        sa.PrimaryKeyConstraint('id'),
    )
    op.create_index('ix_bookmarks_user_id', 'bookmarks', ['user_id'])
    op.create_index('ix_bookmarks_book_id', 'bookmarks', ['book_id'])

    op.create_table(
        'reading_stats',
        sa.Column('user_id', postgresql.UUID(as_uuid=True), nullable=False),
        sa.Column('book_id', postgresql.UUID(as_uuid=True), nullable=False),
        sa.Column('sessions_count', sa.Integer(), nullable=False, server_default='0'),
        sa.Column('average_speed', sa.Integer(), nullable=False, server_default='0'),
        sa.Column('completion_rate', sa.Float(), nullable=False, server_default='0.0'),
        sa.Column('started_at', _tz, nullable=True),
        sa.Column('completed_at', _tz, nullable=True),
        sa.Column('id', postgresql.UUID(as_uuid=True), nullable=False),
        sa.Column('created_at', _tz, server_default=_now, nullable=False),
        sa.Column('updated_at', _tz, server_default=_now, nullable=False),
        sa.Column('deleted_at', _tz, nullable=True),
        sa.PrimaryKeyConstraint('id'),
        sa.UniqueConstraint('user_id', 'book_id', name='uq_reading_stats_user_book'),
    )
    op.create_index('ix_reading_stats_user_id', 'reading_stats', ['user_id'])
    op.create_index('ix_reading_stats_book_id', 'reading_stats', ['book_id'])

    # === 笔记领域 ===
    op.create_table(
        'notes',
        sa.Column('user_id', postgresql.UUID(as_uuid=True), nullable=False),
        sa.Column('book_id', postgresql.UUID(as_uuid=True), nullable=False),
        sa.Column('chapter_index', sa.Integer(), nullable=True),
        sa.Column('content', sa.Text(), nullable=False),
        sa.Column('highlight', sa.Text(), nullable=True),
        sa.Column('position_start', sa.Float(), nullable=True),
        sa.Column('position_end', sa.Float(), nullable=True),
        sa.Column('note_type', sa.String(20), nullable=False),
        sa.Column('color', sa.String(20), nullable=True),
        sa.Column('id', postgresql.UUID(as_uuid=True), nullable=False),
        sa.Column('created_at', _tz, server_default=_now, nullable=False),
        sa.Column('updated_at', _tz, server_default=_now, nullable=False),
        sa.Column('deleted_at', _tz, nullable=True),
        sa.PrimaryKeyConstraint('id'),
    )
    op.create_index('ix_notes_user_id', 'notes', ['user_id'])
    op.create_index('ix_notes_book_id', 'notes', ['book_id'])

    op.create_table(
        'vocabulary',
        sa.Column('user_id', postgresql.UUID(as_uuid=True), nullable=False),
        sa.Column('book_id', postgresql.UUID(as_uuid=True), nullable=False),
        sa.Column('word', sa.String(255), nullable=False),
        sa.Column('context_sentence', sa.Text(), nullable=True),
        sa.Column('chapter_index', sa.Integer(), nullable=True),
        sa.Column('position', sa.Float(), nullable=True),
        sa.Column('definition', sa.Text(), nullable=True),
        sa.Column('phonetic', sa.String(255), nullable=True),
        sa.Column('part_of_speech', sa.String(50), nullable=True),
        sa.Column('mastery_level', sa.String(20), nullable=False, server_default='new'),
        sa.Column('review_count', sa.Integer(), nullable=False, server_default='0'),
        sa.Column('next_review_at', _tz, nullable=True),
        sa.Column('id', postgresql.UUID(as_uuid=True), nullable=False),
        sa.Column('created_at', _tz, server_default=_now, nullable=False),
        sa.Column('updated_at', _tz, server_default=_now, nullable=False),
        sa.Column('deleted_at', _tz, nullable=True),
        sa.PrimaryKeyConstraint('id'),
    )
    op.create_index('ix_vocabulary_user_id', 'vocabulary', ['user_id'])
    op.create_index('ix_vocabulary_book_id', 'vocabulary', ['book_id'])

    # === 知识领域 ===
    op.create_table(
        'knowledge_links',
        sa.Column('user_id', postgresql.UUID(as_uuid=True), nullable=False),
        sa.Column('source_type', sa.String(20), nullable=False),
        sa.Column('source_id', postgresql.UUID(as_uuid=True), nullable=False),
        sa.Column('target_type', sa.String(20), nullable=False),
        sa.Column('target_id', postgresql.UUID(as_uuid=True), nullable=False),
        sa.Column('relationship_type', sa.String(50), nullable=False),
        sa.Column('similarity_score', sa.Float(), nullable=True),
        sa.Column('description', sa.Text(), nullable=True),
        sa.Column('id', postgresql.UUID(as_uuid=True), nullable=False),
        sa.Column('created_at', _tz, server_default=_now, nullable=False),
        sa.Column('updated_at', _tz, server_default=_now, nullable=False),
        sa.PrimaryKeyConstraint('id'),
    )
    op.create_index('ix_knowledge_links_user_id', 'knowledge_links', ['user_id'])

    op.create_table(
        'theme_cards',
        sa.Column('user_id', postgresql.UUID(as_uuid=True), nullable=False),
        sa.Column('title', sa.String(255), nullable=False),
        sa.Column('description', sa.Text(), nullable=True),
        sa.Column('topic', sa.String(255), nullable=True),
        sa.Column('cover_image_url', sa.String(500), nullable=True),
        sa.Column('ai_summary', sa.Text(), nullable=True),
        sa.Column('item_count', sa.Integer(), nullable=False, server_default='0'),
        sa.Column('id', postgresql.UUID(as_uuid=True), nullable=False),
        sa.Column('created_at', _tz, server_default=_now, nullable=False),
        sa.Column('updated_at', _tz, server_default=_now, nullable=False),
        sa.PrimaryKeyConstraint('id'),
    )
    op.create_index('ix_theme_cards_user_id', 'theme_cards', ['user_id'])

    op.create_table(
        'theme_card_items',
        sa.Column('theme_card_id', postgresql.UUID(as_uuid=True), nullable=False),
        sa.Column('source_type', sa.String(20), nullable=False),
        sa.Column('source_id', postgresql.UUID(as_uuid=True), nullable=False),
        sa.Column('sort_order', sa.Integer(), nullable=False, server_default='0'),
        sa.Column('created_at', _tz, server_default=_now, nullable=False),
        sa.Column('id', postgresql.UUID(as_uuid=True), nullable=False),
        sa.PrimaryKeyConstraint('id'),
    )
    op.create_index('ix_theme_card_items_theme_card_id', 'theme_card_items', ['theme_card_id'])

    # === 创作领域 ===
    op.create_table(
        'creations',
        sa.Column('user_id', postgresql.UUID(as_uuid=True), nullable=False),
        sa.Column('title', sa.String(500), nullable=False),
        sa.Column('content', sa.Text(), nullable=True),
        sa.Column('status', sa.String(20), nullable=False, server_default='draft'),
        sa.Column('platform', sa.String(50), nullable=True),
        sa.Column('word_count', sa.Integer(), nullable=False, server_default='0'),
        sa.Column('id', postgresql.UUID(as_uuid=True), nullable=False),
        sa.Column('created_at', _tz, server_default=_now, nullable=False),
        sa.Column('updated_at', _tz, server_default=_now, nullable=False),
        sa.Column('deleted_at', _tz, nullable=True),
        sa.PrimaryKeyConstraint('id'),
    )
    op.create_index('ix_creations_user_id', 'creations', ['user_id'])

    op.create_table(
        'creation_materials',
        sa.Column('creation_id', postgresql.UUID(as_uuid=True), nullable=False),
        sa.Column('source_type', sa.String(20), nullable=False),
        sa.Column('source_id', postgresql.UUID(as_uuid=True), nullable=False),
        sa.Column('excerpt', sa.Text(), nullable=True),
        sa.Column('sort_order', sa.Integer(), nullable=False, server_default='0'),
        sa.Column('id', postgresql.UUID(as_uuid=True), nullable=False),
        sa.Column('created_at', _tz, server_default=_now, nullable=False),
        sa.Column('updated_at', _tz, server_default=_now, nullable=False),
        sa.PrimaryKeyConstraint('id'),
    )
    op.create_index('ix_creation_materials_creation_id', 'creation_materials', ['creation_id'])

    # === 插件领域 ===
    op.create_table(
        'plugins',
        sa.Column('user_id', postgresql.UUID(as_uuid=True), nullable=False),
        sa.Column('name', sa.String(255), nullable=False),
        sa.Column('version', sa.String(50), nullable=False),
        sa.Column('description', sa.Text(), nullable=True),
        sa.Column('author', sa.String(255), nullable=True),
        sa.Column('source_url', sa.String(1000), nullable=True),
        sa.Column('config', sa.Text(), nullable=True),
        sa.Column('is_enabled', sa.Boolean(), nullable=False, server_default='true'),
        sa.Column('installed_at', _tz, nullable=False),
        sa.Column('id', postgresql.UUID(as_uuid=True), nullable=False),
        sa.Column('created_at', _tz, server_default=_now, nullable=False),
        sa.Column('updated_at', _tz, server_default=_now, nullable=False),
        sa.Column('deleted_at', _tz, nullable=True),
        sa.PrimaryKeyConstraint('id'),
    )
    op.create_index('ix_plugins_user_id', 'plugins', ['user_id'])

    # === 对话领域 ===
    op.create_table(
        'conversations',
        sa.Column('user_id', postgresql.UUID(as_uuid=True), nullable=False),
        sa.Column('book_id', postgresql.UUID(as_uuid=True), nullable=True),
        sa.Column('title', sa.String(255), nullable=True),
        sa.Column('conversation_type', sa.String(30), nullable=False),
        sa.Column('context_data', sa.Text(), nullable=True),
        sa.Column('message_count', sa.Integer(), nullable=False, server_default='0'),
        sa.Column('last_message_at', _tz, nullable=True),
        sa.Column('id', postgresql.UUID(as_uuid=True), nullable=False),
        sa.Column('created_at', _tz, server_default=_now, nullable=False),
        sa.Column('updated_at', _tz, server_default=_now, nullable=False),
        sa.PrimaryKeyConstraint('id'),
    )
    op.create_index('ix_conversations_user_id', 'conversations', ['user_id'])
    op.create_index('ix_conversations_book_id', 'conversations', ['book_id'])

    op.create_table(
        'messages',
        sa.Column('conversation_id', postgresql.UUID(as_uuid=True), nullable=False),
        sa.Column('role', sa.String(20), nullable=False),
        sa.Column('content', sa.Text(), nullable=False),
        sa.Column('metadata', sa.Text(), nullable=True),
        sa.Column('created_at', _tz, server_default=_now, nullable=False),
        sa.Column('id', postgresql.UUID(as_uuid=True), nullable=False),
        sa.PrimaryKeyConstraint('id'),
    )
    op.create_index('ix_messages_conversation_id', 'messages', ['conversation_id'])


def downgrade() -> None:
    """回退：删除所有业务表（逆序）。"""
    op.drop_table('messages')
    op.drop_table('conversations')
    op.drop_table('plugins')
    op.drop_table('creation_materials')
    op.drop_table('creations')
    op.drop_table('theme_card_items')
    op.drop_table('theme_cards')
    op.drop_table('knowledge_links')
    op.drop_table('vocabulary')
    op.drop_table('notes')
    op.drop_table('reading_stats')
    op.drop_table('bookmarks')
    op.drop_table('reading_progress')
    op.drop_table('book_embeddings')
    op.drop_table('book_chapters')
    op.drop_table('books')
    op.drop_table('subscriptions')
    op.drop_table('user_profiles')
    op.drop_table('users')
