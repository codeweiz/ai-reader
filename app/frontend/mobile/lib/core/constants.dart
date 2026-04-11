/// 全局常量定义
library;

/// API 基础地址
const String kApiBaseUrl = 'http://localhost:8000/api';

/// AI Agent 基础地址
const String kAiAgentBaseUrl = 'http://localhost:8001';

/// 默认动画时长
const Duration kDefaultAnimationDuration = Duration(milliseconds: 300);

/// 即时释义卡片目标响应时间
const Duration kGlossaryResponseTarget = Duration(milliseconds: 300);

/// 侧边面板动画时长
const Duration kSidePanelAnimationDuration = Duration(milliseconds: 250);

/// 默认分页大小
const int kDefaultPageSize = 20;

/// 书架网格列数（手机）
const int kLibraryGridColumns = 3;

/// 阅读器正文最大宽度（大屏居中）
const double kReaderMaxContentWidth = 640.0;

/// 最小触控目标尺寸（M3 标准）
const double kMinTouchTarget = 48.0;

/// 数据库文件名
const String kDatabaseFileName = 'ai_reader.db';

/// 同步重试间隔
const Duration kSyncRetryInterval = Duration(seconds: 30);

/// 同步批次大小
const int kSyncBatchSize = 50;

/// 支持的书籍格式
const List<String> kSupportedFormats = ['epub', 'pdf', 'txt', 'mobi'];

/// AI 索引状态
class AiIndexStatus {
  const AiIndexStatus._();

  static const String pending = 'pending';
  static const String indexing = 'indexing';
  static const String ready = 'ready';
  static const String failed = 'failed';
}

/// 笔记类型
class NoteType {
  const NoteType._();

  static const String highlight = 'highlight';
  static const String note = 'note';
  static const String bookmark = 'bookmark';
}
