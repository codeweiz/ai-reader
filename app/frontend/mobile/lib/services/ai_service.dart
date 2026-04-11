/// AI 服务
///
/// 封装 LLM API 调用，提供章节总结、语境翻译、PDF 视觉解析等能力。
/// 当前阶段直接从客户端调用，后续可切换为通过后端代理。
/// 接口设计便于替换真实 LLM 实现，未配置 API Key 时返回友好提示。
library;

/// PDF 页面解析内容
///
/// 表示 AI 视觉模型对单个 PDF 页面的解析结果。
/// 包含 HTML 格式的结构化内容和纯文本。
class PdfPageContent {
  const PdfPageContent({
    required this.pageNumber,
    required this.htmlContent,
    required this.plainText,
  });

  /// 页码（从 1 开始）
  final int pageNumber;

  /// HTML 格式的结构化内容
  final String htmlContent;

  /// 纯文本内容（用于搜索、索引）
  final String plainText;
}

/// 语境翻译结果
///
/// 包含原文、译文、语境释义和源语言检测信息。
class TranslationResult {
  const TranslationResult({
    required this.originalText,
    required this.translation,
    this.contextExplanation,
    this.sourceLanguage,
  });

  /// 用户选中的原文
  final String originalText;

  /// 翻译结果
  final String translation;

  /// 结合上下文的释义（可选）
  final String? contextExplanation;

  /// 检测到的源语言（如"中文"、"英文"）
  final String? sourceLanguage;
}

/// AI 服务 — LLM 能力封装
///
/// 所有 AI 方法均为异步，返回结果或抛出异常。
/// 当前为模拟实现，通过构造器参数可切换为真实 LLM 后端。
class AiService {
  AiService({this.apiKey});

  /// LLM API Key（为空时使用模拟实现）
  final String? apiKey;

  /// 是否已配置 API Key
  bool get isConfigured => apiKey != null && apiKey!.isNotEmpty;

  /// 生成章节总结
  ///
  /// [chapterTitle] 章节标题
  /// [chapterContent] 章节纯文本内容
  /// [bookTitle] 书名（提供上下文）
  /// 返回 Markdown 格式的总结文本
  ///
  /// 未配置 API Key 时返回引导文案，不抛异常。
  Future<String> summarizeChapter({
    required String chapterTitle,
    required String chapterContent,
    required String bookTitle,
  }) async {
    if (!isConfigured) {
      return _buildPlaceholderSummary(
        chapterTitle: chapterTitle,
        chapterContent: chapterContent,
        bookTitle: bookTitle,
      );
    }

    // TODO: 接入真实 LLM API
    // 预留接口：POST /api/ai/summarize
    // 请求体：{ bookTitle, chapterTitle, chapterContent }
    // 响应体：{ summary: string (markdown) }
    //
    // 真实实现示例：
    // final response = await _dio.post('/api/ai/summarize', data: {
    //   'book_title': bookTitle,
    //   'chapter_title': chapterTitle,
    //   'chapter_content': chapterContent,
    // });
    // return response.data['summary'] as String;

    // 当前模拟延迟
    await Future<void>.delayed(const Duration(seconds: 1));
    return _buildPlaceholderSummary(
      chapterTitle: chapterTitle,
      chapterContent: chapterContent,
      bookTitle: bookTitle,
    );
  }

  /// 语境翻译 — 选中文本带上下文翻译
  ///
  /// [selectedText] 用户选中的文本
  /// [surroundingContext] 选中文本所在的段落/上下文（前后约 200 字）
  /// [bookTitle] 书名（提供更准确的领域语境）
  /// [targetLanguage] 目标语言（默认中文）
  ///
  /// 未配置 API Key 时返回引导文案，不抛异常。
  Future<TranslationResult> translateInContext({
    required String selectedText,
    String? surroundingContext,
    String? bookTitle,
    String targetLanguage = '中文',
  }) async {
    final detectedLanguage = _detectLanguage(selectedText);

    if (!isConfigured) {
      return TranslationResult(
        originalText: selectedText,
        translation: '【语境翻译即将上线】',
        contextExplanation: '配置 API Key 后，AI 将结合上下文为你提供精准翻译',
        sourceLanguage: detectedLanguage,
      );
    }

    // TODO: 接入真实 LLM API
    // 预留接口：POST /api/ai/translate
    // 请求体：{
    //   'selected_text': selectedText,
    //   'context': surroundingContext,
    //   'book_title': bookTitle,
    //   'target_language': targetLanguage,
    // }
    // 响应体：{
    //   'translation': string,
    //   'context_explanation': string | null,
    //   'source_language': string,
    // }

    // 当前模拟延迟
    await Future<void>.delayed(const Duration(milliseconds: 800));
    return TranslationResult(
      originalText: selectedText,
      translation: '【语境翻译即将上线】',
      contextExplanation: '配置 API Key 后，AI 将结合上下文为你提供精准翻译',
      sourceLanguage: detectedLanguage,
    );
  }

  /// 简单语言检测（中文 / 英文 / 其他）
  ///
  /// 统计中文字符占比：超过 30% 判定为中文，否则为英文。
  /// 后续可替换为更精确的语言检测库。
  String _detectLanguage(String text) {
    if (text.isEmpty) return '未知';
    final chineseCount = RegExp(r'[\u4e00-\u9fff]').allMatches(text).length;
    if (chineseCount > text.length * 0.3) return '中文';
    return '英文';
  }

  /// PDF 页面转结构化内容
  ///
  /// 将 PDF 页面图片通过 AI 视觉模型解析为结构化 HTML。
  /// 当前为模拟实现，后续接入 Claude Vision / GPT-4o。
  ///
  /// [pageNumber] 页码（从 1 开始）
  /// [totalPages] 总页数（用于生成上下文提示）
  Future<PdfPageContent> analyzePdfPage({
    required int pageNumber,
    required int totalPages,
  }) async {
    // 模拟 AI 视觉模型处理耗时（每页约 500ms）
    await Future<void>.delayed(const Duration(milliseconds: 500));

    return PdfPageContent(
      pageNumber: pageNumber,
      htmlContent:
          '<h3>第 $pageNumber 页</h3>'
          '<p>【AI 视觉解析即将上线】'
          '配置 API Key 后，AI 将自动识别文字、表格和图片，'
          '生成结构化的阅读内容。</p>',
      plainText: '第 $pageNumber 页内容（共 $totalPages 页）',
    );
  }

  /// PDF 转结构化内容 — 完整流程
  ///
  /// 逐页调用 AI 视觉模型解析 PDF 内容。
  /// [pdfPath] PDF 文件本地路径
  /// [totalPages] PDF 总页数
  /// [onProgress] 进度回调（当前页, 总页数）
  ///
  /// 返回所有页面的解析结果列表。
  Future<List<PdfPageContent>> convertPdfToStructured({
    required String pdfPath,
    required int totalPages,
    void Function(int current, int total)? onProgress,
  }) async {
    final pages = <PdfPageContent>[];
    for (var i = 1; i <= totalPages; i++) {
      final page = await analyzePdfPage(pageNumber: i, totalPages: totalPages);
      pages.add(page);
      onProgress?.call(i, totalPages);
    }
    return pages;
  }

  /// 构建占位总结文案（未接入 LLM 时使用）
  String _buildPlaceholderSummary({
    required String chapterTitle,
    required String chapterContent,
    required String bookTitle,
  }) {
    final charCount = chapterContent.length;
    final displayTitle = chapterTitle.isNotEmpty ? chapterTitle : '本章';

    final buffer = StringBuffer()
      ..writeln('$displayTitle')
      ..writeln()
      ..writeln('本章约 $charCount 字');

    if (bookTitle.isNotEmpty) {
      buffer
        ..writeln()
        ..writeln('选自《$bookTitle》');
    }

    buffer
      ..writeln()
      ..writeln('AI 总结功能即将上线')
      ..writeln()
      ..writeln('配置 API Key 后，AI 将为你生成：')
      ..writeln('- 核心观点提炼')
      ..writeln('- 关键概念解释')
      ..writeln('- 与前文的关联')
      ..writeln()
      ..writeln('想聊的时候我都在');

    return buffer.toString();
  }
}
