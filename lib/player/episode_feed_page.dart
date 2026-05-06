import 'dart:async';

import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';

import 'demo_video_sources.dart';
import 'widgets/heart_burst_overlay.dart';
import 'widgets/player_progress_scrubber.dart';
import 'widgets/retention_paywall.dart';
import 'widgets/video_buffering_skeleton.dart';

class EpisodeFeedPage extends StatefulWidget {
  const EpisodeFeedPage({
    super.key,
    required this.videoUrl,
    required this.isActive,
  });

  final String videoUrl;
  final bool isActive;

  @override
  State<EpisodeFeedPage> createState() => _EpisodeFeedPageState();
}

class _EpisodeFeedPageState extends State<EpisodeFeedPage>
    with AutomaticKeepAliveClientMixin, TickerProviderStateMixin {
  VideoPlayerController? _controller;

  late final AnimationController _paywallAnim;

  bool _paywallReached = false;
  bool _loadFailed = false;
  Object? _loadError;

  /// Wall-clock-ish accumulation while this page is focused and playback is playing.
  final Stopwatch _retentionElapsed = Stopwatch();

  bool _heartActive = false;
  int _heartTick = 0;
  Offset _heartAt = Offset.zero;

  @override
  void initState() {
    super.initState();
    _paywallAnim = AnimationController(vsync: this, duration: const Duration(milliseconds: 740));
    unawaited(_startPlayback());
  }

  Future<void> _startPlayback() async {
    await _disposeController();

    setState(() {
      _loadFailed = false;
      _loadError = null;
      _paywallReached = false;
      _retentionElapsed.reset();
    });

    final uri = Uri.parse(widget.videoUrl);
    final lower = uri.toString().toLowerCase();
    final hintsHls =
        lower.contains('.m3u8') || lower.contains('.ism/'); // Typical HLS playlists / MSS-style paths.

    final c = VideoPlayerController.networkUrl(
      uri,
      httpHeaders: kDemoVideoHttpHeaders,
      videoPlayerOptions: VideoPlayerOptions(mixWithOthers: true),
      formatHint: hintsHls ? VideoFormat.hls : null,
    );
    _controller = c;

    c.addListener(_onVideoValue);

    try {
      await c.setLooping(true);
      await c.initialize();

      if (c.value.hasError) {
        throw Exception(c.value.errorDescription ?? 'Video error');
      }

      if (!mounted) return;

      if (widget.isActive && !_paywallReached) {
        await c.play();
      }
    } catch (e) {
      if (!mounted) return;
      await _disposeController();
      setState(() {
        _loadFailed = true;
        _loadError = e;
      });
      return;
    }

    if (!mounted) return;
    setState(() {});
    _syncRetentionStopwatch();
  }

  Future<void> _disposeController() async {
    final c = _controller;
    if (c != null) {
      c.removeListener(_onVideoValue);
      await c.dispose();
      _controller = null;
    }
  }

  Future<void> _handleFatalPlaybackError(Object message) async {
    await _disposeController();
    if (!mounted) return;
    setState(() {
      _loadFailed = true;
      _loadError = message;
    });
  }

  void _onVideoValue() {
    final c = _controller;
    if (c == null) return;

    if (!_loadFailed && c.value.hasError && c.value.isInitialized) {
      final message = c.value.errorDescription ?? 'Playback error';
      unawaited(_handleFatalPlaybackError(message));
      return;
    }

    _maybeTriggerPaywallAndNotify();
    _syncRetentionStopwatch();
  }

  void _maybeTriggerPaywallAndNotify() {
    if (_paywallReached) return;
    final c = _controller;
    if (c == null || !c.value.isInitialized) return;

    final reachedByTimeline = c.value.position >= const Duration(seconds: 10);
    final reachedByWatch = _retentionElapsed.elapsed >= const Duration(seconds: 10);

    if (!(reachedByTimeline || reachedByWatch)) return;

    _paywallReached = true;
    if (c.value.isPlaying) {
      c.pause();
    }
    _retentionElapsed.stop();

    _paywallAnim.forward(from: 0);
    setState(() {});
  }

  void _syncRetentionStopwatch() {
    final c = _controller;
    if (c == null || !c.value.isInitialized || _paywallReached) {
      _retentionElapsed.stop();
      return;
    }

    final shouldAccumulate = widget.isActive && c.value.isPlaying;
    if (shouldAccumulate) {
      if (!_retentionElapsed.isRunning) {
        _retentionElapsed.start();
      }
    } else if (_retentionElapsed.isRunning) {
      _retentionElapsed.stop();
    }
  }

  @override
  void didUpdateWidget(covariant EpisodeFeedPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    final c = _controller;
    if (c == null || !c.value.isInitialized) return;
    if (oldWidget.isActive == widget.isActive) return;

    if (widget.isActive) {
      if (!_paywallReached) {
        c.play();
      }
    } else {
      c.pause();
    }

    _syncRetentionStopwatch();
    _maybeTriggerPaywallAndNotify();
  }

  Future<void> _seekTo(Duration position) async {
    final c = _controller;
    if (c == null || !c.value.isInitialized) return;
    await c.seekTo(position);
    if (widget.isActive && !_paywallReached) {
      await c.play();
    }
  }

  void _spawnHeart(TapDownDetails d) {
    setState(() {
      _heartActive = true;
      _heartTick++;
      _heartAt = d.localPosition;
    });
  }

  void _onHeartFullyIdle() {
    if (!mounted) return;
    setState(() {
      _heartActive = false;
    });
  }

  @override
  void dispose() {
    _retentionElapsed.stop();
    final c = _controller;
    if (c != null) {
      c.removeListener(_onVideoValue);
      _controller = null;
      unawaited(c.dispose());
    }
    _paywallAnim.dispose();
    super.dispose();
  }

  @override
  bool get wantKeepAlive => true;

  @override
  Widget build(BuildContext context) {
    super.build(context);

    return Stack(
      fit: StackFit.expand,
      clipBehavior: Clip.none,
      children: [
        const ColoredBox(color: Colors.black),
        if (_loadFailed)
          _InlineLoadError(error: _loadError, onRetry: () => unawaited(_startPlayback())),
        // Initial controller allocation happens before initialization completes.
        if (!_loadFailed && _controller != null)
          Positioned.fill(
            child: ValueListenableBuilder<VideoPlayerValue>(
              valueListenable: _controller!,
              builder: (context, v, _) {
                final ready = v.isInitialized && !v.hasError;
                final showSkeleton = !v.isInitialized || (v.isBuffering && !v.hasError);

                final c = _controller!;
                return Stack(
                  fit: StackFit.expand,
                  clipBehavior: Clip.none,
                  children: [
                    if (ready)
                      RepaintBoundary(
                        child: FittedBox(
                          fit: BoxFit.cover,
                          child: SizedBox(
                            width: v.size.width,
                            height: v.size.height,
                            child: VideoPlayer(c),
                          ),
                        ),
                      ),
                    if (showSkeleton) const Positioned.fill(child: VideoBufferingSkeleton()),
                  ],
                );
              },
            ),
          )
        else if (!_loadFailed)
          const Positioned.fill(child: VideoBufferingSkeleton()),
        if (_heartActive)
          HeartBurstOverlay(
            key: const ValueKey<String>('episode_heart_burst'),
            interactionTick: _heartTick,
            localPosition: _heartAt,
            onFullyIdle: _onHeartFullyIdle,
          ),
        if ((_controller?.value.isInitialized ?? false) && !_paywallReached && !_loadFailed)
          ValueListenableBuilder<VideoPlayerValue>(
            valueListenable: _controller!,
            builder: (context, pv, _) {
              return Positioned.fill(
                child: PlayerProgressScrubber(
                  duration: pv.duration,
                  position: pv.position,
                  enabled: !_paywallReached && !pv.hasError,
                  onSeek: (d) => _seekTo(d),
                  onDoubleTapDown: _spawnHeart,
                ),
              );
            },
          ),
        if (_paywallReached)
          RetentionPaywall(
            animation: _paywallAnim,
            onUnlock: () {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Unlock flow is not wired yet — polish pass only.'),
                  behavior: SnackBarBehavior.floating,
                ),
              );
            },
          ),
      ],
    );
  }
}

class _InlineLoadError extends StatelessWidget {
  const _InlineLoadError({required this.error, required this.onRetry});

  final Object? error;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 360),
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.06),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: Colors.white24),
            ),
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.wifi_tethering_error_rounded, color: Colors.white70, size: 40),
                  const SizedBox(height: 12),
                  Text(
                    'Could not load this clip',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          color: Colors.white,
                          fontWeight: FontWeight.w800,
                        ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    error == null ? 'Network or source error (often HTTP 403).' : '$error',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: Colors.white70,
                          height: 1.35,
                        ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 16),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton(
                      onPressed: onRetry,
                      child: const Text('Retry'),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
