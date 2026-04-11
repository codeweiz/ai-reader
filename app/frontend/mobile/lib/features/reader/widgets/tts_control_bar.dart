/// TTS 播放控制条
///
/// 在阅读器底部显示播放/暂停/停止控制。
/// 显示当前播放的文本片段预览，提供直观的播放状态反馈。
/// 使用 M3 色彩体系，不硬编码颜色。
library;

import 'package:flutter/material.dart';

import '../../../services/tts_service.dart';

/// TTS 播放控制条
///
/// 悬浮在阅读器底部（底栏上方），仅在 TTS 活跃时显示。
/// 包含：文本预览 + 播放/暂停按钮 + 停止按钮。
///
/// [ttsState] 当前 TTS 播放状态
/// [currentText] 当前正在朗读的文本（用于预览）
/// [onPlayPause] 播放/暂停切换回调
/// [onStop] 停止朗读回调
class TtsControlBar extends StatelessWidget {
  const TtsControlBar({
    super.key,
    required this.ttsState,
    required this.currentText,
    required this.onPlayPause,
    required this.onStop,
  });

  final TtsState ttsState;
  final String currentText;
  final VoidCallback onPlayPause;
  final VoidCallback onStop;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    // 仅在播放或暂停时显示
    final isActive =
        ttsState == TtsState.playing || ttsState == TtsState.paused;

    return AnimatedSlide(
      offset: isActive ? Offset.zero : const Offset(0, 1),
      duration: const Duration(milliseconds: 200),
      curve: Curves.easeInOut,
      child: AnimatedOpacity(
        opacity: isActive ? 1.0 : 0.0,
        duration: const Duration(milliseconds: 200),
        child: Container(
          margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          decoration: BoxDecoration(
            color: colorScheme.primaryContainer,
            borderRadius: BorderRadius.circular(28),
            boxShadow: [
              BoxShadow(
                color: colorScheme.shadow.withValues(alpha: 0.1),
                blurRadius: 8,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Row(
            children: [
              // 播放状态图标（带动画指示）
              _PlayingIndicator(isPlaying: ttsState == TtsState.playing),
              const SizedBox(width: 12),
              // 文本预览
              Expanded(
                child: Text(
                  _previewText,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: colorScheme.onPrimaryContainer,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(width: 8),
              // 播放/暂停按钮
              IconButton(
                onPressed: onPlayPause,
                icon: Icon(
                  ttsState == TtsState.playing
                      ? Icons.pause_rounded
                      : Icons.play_arrow_rounded,
                  color: colorScheme.onPrimaryContainer,
                ),
                style: IconButton.styleFrom(
                  backgroundColor: colorScheme.onPrimaryContainer.withValues(
                    alpha: 0.1,
                  ),
                ),
                tooltip: ttsState == TtsState.playing ? '暂停朗读' : '继续朗读',
              ),
              const SizedBox(width: 4),
              // 停止按钮
              IconButton(
                onPressed: onStop,
                icon: Icon(
                  Icons.stop_rounded,
                  color: colorScheme.onPrimaryContainer,
                ),
                tooltip: '停止朗读',
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// 文本预览 — 截取前 50 字并添加朗读状态提示
  String get _previewText {
    if (currentText.isEmpty) return '准备朗读...';
    final preview = currentText.length > 50
        ? '${currentText.substring(0, 50)}...'
        : currentText;
    return preview.replaceAll('\n', ' ');
  }
}

/// 播放中指示器 — 模拟声波动画
///
/// 播放时显示动态波纹效果，暂停时静止。
class _PlayingIndicator extends StatefulWidget {
  const _PlayingIndicator({required this.isPlaying});

  final bool isPlaying;

  @override
  State<_PlayingIndicator> createState() => _PlayingIndicatorState();
}

class _PlayingIndicatorState extends State<_PlayingIndicator>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    );
    if (widget.isPlaying) {
      _controller.repeat(reverse: true);
    }
  }

  @override
  void didUpdateWidget(_PlayingIndicator oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isPlaying && !oldWidget.isPlaying) {
      _controller.repeat(reverse: true);
    } else if (!widget.isPlaying && oldWidget.isPlaying) {
      _controller.stop();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        return Row(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: List.generate(3, (index) {
            // 每根柱子有不同的相位偏移
            final phase = index * 0.2;
            final value = widget.isPlaying
                ? ((_controller.value + phase) % 1.0)
                : 0.3;
            final height = 6.0 + value * 10.0;

            return Container(
              width: 3,
              height: height,
              margin: const EdgeInsets.symmetric(horizontal: 1),
              decoration: BoxDecoration(
                color: colorScheme.onPrimaryContainer,
                borderRadius: BorderRadius.circular(1.5),
              ),
            );
          }),
        );
      },
    );
  }
}
