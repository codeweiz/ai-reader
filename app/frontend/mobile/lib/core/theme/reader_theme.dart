/// 阅读器自定义主题层
///
/// 通过 ThemeExtension 扩展 M3，为阅读器提供独立的精细排版控制。
/// 阅读器追求极简沉浸，不使用 M3 组件的默认阴影/圆角。
library;

import 'package:flutter/material.dart';

/// 阅读器主题扩展
///
/// 独立于 M3 的阅读器排版与视觉配置，支持 Light / Dark / E-Ink 三套预设，
/// 用户可在阅读器设置中调整字号、行距、背景色等。
class ReaderTheme extends ThemeExtension<ReaderTheme> {
  const ReaderTheme({
    required this.bodyStyle,
    required this.headingStyle,
    required this.backgroundColor,
    required this.textColor,
    required this.lineSpacing,
    required this.paragraphSpacing,
    required this.contentPadding,
    required this.enableAnimation,
  });

  /// 正文样式（字体、字号、行高、字距）
  final TextStyle bodyStyle;

  /// 标题样式
  final TextStyle headingStyle;

  /// 阅读背景色（支持护眼色温）
  final Color backgroundColor;

  /// 正文颜色
  final Color textColor;

  /// 行距（1.5 ~ 2.5 可调）
  final double lineSpacing;

  /// 段距
  final double paragraphSpacing;

  /// 内容边距
  final EdgeInsets contentPadding;

  /// 是否启用动画（E-Ink 关闭）
  final bool enableAnimation;

  /// 浅色阅读主题 — 暖白背景，适合日间阅读
  factory ReaderTheme.light() {
    return ReaderTheme(
      bodyStyle: const TextStyle(
        fontSize: 18.0,
        height: 1.8,
        letterSpacing: 0.3,
        fontWeight: FontWeight.w400,
        color: Color(0xFF2C2C2C),
      ),
      headingStyle: const TextStyle(
        fontSize: 24.0,
        height: 1.4,
        fontWeight: FontWeight.w600,
        color: Color(0xFF1A1A1A),
      ),
      backgroundColor: const Color(0xFFF8F4EE), // 暖白，非纯白，护眼
      textColor: const Color(0xFF2C2C2C),
      lineSpacing: 1.8,
      paragraphSpacing: 16.0,
      contentPadding: const EdgeInsets.symmetric(
        horizontal: 24.0,
        vertical: 16.0,
      ),
      enableAnimation: true,
    );
  }

  /// 深色阅读主题 — OLED 友好，降低蓝光
  factory ReaderTheme.dark() {
    return ReaderTheme(
      bodyStyle: const TextStyle(
        fontSize: 18.0,
        height: 1.8,
        letterSpacing: 0.3,
        fontWeight: FontWeight.w400,
        color: Color(0xFFD8D4CF),
      ),
      headingStyle: const TextStyle(
        fontSize: 24.0,
        height: 1.4,
        fontWeight: FontWeight.w600,
        color: Color(0xFFE8E4DF),
      ),
      backgroundColor: const Color(0xFF121212), // 真正的深色
      textColor: const Color(0xFFD8D4CF), // 柔和的暖白文字，非纯白
      lineSpacing: 1.8,
      paragraphSpacing: 16.0,
      contentPadding: const EdgeInsets.symmetric(
        horizontal: 24.0,
        vertical: 16.0,
      ),
      enableAnimation: true,
    );
  }

  /// 墨水屏阅读主题 — 纯黑白高对比，禁用动画
  factory ReaderTheme.eink() {
    return ReaderTheme(
      bodyStyle: const TextStyle(
        fontSize: 20.0, // 墨水屏字号稍大
        height: 1.8,
        letterSpacing: 0.2,
        fontWeight: FontWeight.w400,
        color: Colors.black,
      ),
      headingStyle: const TextStyle(
        fontSize: 26.0,
        height: 1.4,
        fontWeight: FontWeight.w700,
        color: Colors.black,
      ),
      backgroundColor: Colors.white,
      textColor: Colors.black,
      lineSpacing: 1.8,
      paragraphSpacing: 18.0,
      contentPadding: const EdgeInsets.symmetric(
        horizontal: 20.0,
        vertical: 12.0,
      ),
      enableAnimation: false, // 墨水屏禁用所有动画
    );
  }

  @override
  ReaderTheme copyWith({
    TextStyle? bodyStyle,
    TextStyle? headingStyle,
    Color? backgroundColor,
    Color? textColor,
    double? lineSpacing,
    double? paragraphSpacing,
    EdgeInsets? contentPadding,
    bool? enableAnimation,
  }) {
    return ReaderTheme(
      bodyStyle: bodyStyle ?? this.bodyStyle,
      headingStyle: headingStyle ?? this.headingStyle,
      backgroundColor: backgroundColor ?? this.backgroundColor,
      textColor: textColor ?? this.textColor,
      lineSpacing: lineSpacing ?? this.lineSpacing,
      paragraphSpacing: paragraphSpacing ?? this.paragraphSpacing,
      contentPadding: contentPadding ?? this.contentPadding,
      enableAnimation: enableAnimation ?? this.enableAnimation,
    );
  }

  @override
  ReaderTheme lerp(covariant ThemeExtension<ReaderTheme>? other, double t) {
    if (other is! ReaderTheme) return this;
    return ReaderTheme(
      bodyStyle: TextStyle.lerp(bodyStyle, other.bodyStyle, t)!,
      headingStyle: TextStyle.lerp(headingStyle, other.headingStyle, t)!,
      backgroundColor: Color.lerp(backgroundColor, other.backgroundColor, t)!,
      textColor: Color.lerp(textColor, other.textColor, t)!,
      lineSpacing: lineSpacing + (other.lineSpacing - lineSpacing) * t,
      paragraphSpacing:
          paragraphSpacing + (other.paragraphSpacing - paragraphSpacing) * t,
      contentPadding: EdgeInsets.lerp(contentPadding, other.contentPadding, t)!,
      enableAnimation: t < 0.5 ? enableAnimation : other.enableAnimation,
    );
  }
}
