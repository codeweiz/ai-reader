/// MOBI/AZW3 格式转换器
///
/// AZW3 (KF8) 本质上是 EPUB 3 的变体，尝试直接用 EPUB 解析器处理。
/// MOBI 格式较老且解析复杂（PalmDOC 压缩 + MOBI header），暂不支持直接解析。
/// 不支持的情况下返回温暖的提示，引导用户用 Calibre 转换。
library;

import 'epub_parser.dart';

/// MOBI/AZW3 转换结果
///
/// 封装转换成功/失败两种情况。
/// 成功时包含 [EpubParseResult]，失败时包含用户友好的错误信息。
class ConversionResult {
  const ConversionResult._({
    required this.isSuccess,
    this.epubResult,
    this.errorMessage,
  });

  /// 转换成功
  const ConversionResult.success(EpubParseResult result)
    : isSuccess = true,
      epubResult = result,
      errorMessage = null;

  /// 转换失败
  const ConversionResult.failed(String message)
    : isSuccess = false,
      epubResult = null,
      errorMessage = message;

  /// 是否转换成功
  final bool isSuccess;

  /// 转换成功时的 EPUB 解析结果
  final EpubParseResult? epubResult;

  /// 转换失败时的用户友好错误信息
  final String? errorMessage;
}

/// MOBI/AZW3 格式转换器
///
/// AZW3 文件尝试当 EPUB 解析（ZIP + OPF 结构）。
/// MOBI 格式暂不支持直接解析，返回友好的转换引导。
class MobiConverter {
  /// 尝试将 MOBI/AZW3 文件转为 EPUB 章节结构
  ///
  /// [filePath] 文件的本地路径
  /// [extension] 文件扩展名（含点号，如 '.azw3'、'.mobi'），小写
  /// [imageBaseDir] 图片提取目标目录（传递给 EPUB 解析器）
  ///
  /// AZW3 文件尝试直接用 EPUB 解析器处理。
  /// MOBI 格式返回温暖的转换引导提示。
  static Future<ConversionResult> tryConvert(
    String filePath, {
    required String extension,
    String? imageBaseDir,
  }) async {
    final ext = extension.toLowerCase();

    if (ext == '.azw3') {
      return _tryConvertAzw3(filePath, imageBaseDir: imageBaseDir);
    }

    // MOBI 格式暂不支持直接解析
    return const ConversionResult.failed(
      'MOBI 格式暂时需要先转为 EPUB 哦。推荐用 Calibre（免费）转换，几秒就好',
    );
  }

  /// 尝试将 AZW3 当 EPUB 解析
  ///
  /// AZW3 (KF8) 内部结构与 EPUB 3 类似（ZIP + OPF + XHTML）。
  /// 部分 AZW3 可以直接被 EPUB 解析器处理。
  static Future<ConversionResult> _tryConvertAzw3(
    String filePath, {
    String? imageBaseDir,
  }) async {
    try {
      final result = await EpubParser.parse(
        filePath,
        imageBaseDir: imageBaseDir,
      );
      return ConversionResult.success(result);
    } catch (_) {
      return const ConversionResult.failed(
        '这本 AZW3 书的格式比较特殊，建议用 Calibre 转为 EPUB 后再导入',
      );
    }
  }
}
