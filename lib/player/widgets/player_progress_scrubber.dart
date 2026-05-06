import 'package:flutter/material.dart';

class PlayerProgressScrubber extends StatefulWidget {
  const PlayerProgressScrubber({
    super.key,
    required this.duration,
    required this.position,
    required this.onSeek,
    this.enabled = true,
    this.onDoubleTapDown,
  });

  final Duration duration;
  final Duration position;
  final ValueChanged<Duration> onSeek;
  final bool enabled;

  final GestureTapDownCallback? onDoubleTapDown;

  @override
  State<PlayerProgressScrubber> createState() => _PlayerProgressScrubberState();
}

class _PlayerProgressScrubberState extends State<PlayerProgressScrubber> {
  final GlobalKey _hitKey = GlobalKey();

  bool _dragging = false;
  Duration? _previewPosition;
  double? _fingerLocalX;
  double? _fingerLocalY;

  double _fractionForLocalX(double localX, double width) {
    const pad = 20.0;
    final innerW = width - pad * 2;
    final clampedDx = localX.clamp(pad, pad + innerW) - pad;
    return innerW <= 0 ? 0 : clampedDx / innerW;
  }

  Duration _durationFromFraction(double f) {
    final totalMs = widget.duration.inMilliseconds <= 0
        ? 1
        : widget.duration.inMilliseconds;
    final ms = (f * totalMs).round().clamp(0, totalMs);
    return Duration(milliseconds: ms);
  }

  void _updateFromGlobal(Offset global) {
    final box = _hitKey.currentContext?.findRenderObject() as RenderBox?;
    if (box == null) return;

    final local = box.globalToLocal(global);

    final f = _fractionForLocalX(local.dx, box.size.width);
    setState(() {
      _fingerLocalX = local.dx;
      _fingerLocalY = local.dy;
      _previewPosition = _durationFromFraction(f);
    });

    widget.onSeek(_previewPosition!);
  }

  void _onDragStart(DragStartDetails d) {
    if (!widget.enabled || widget.duration == Duration.zero) return;
    setState(() => _dragging = true);
    _updateFromGlobal(d.globalPosition);
  }

  void _onDragUpdate(DragUpdateDetails d) {
    if (!_dragging) return;
    _updateFromGlobal(d.globalPosition);
  }

  void _onDragEnd(DragEndDetails _) {
    if (!_dragging) return;
    setState(() {
      _dragging = false;
      _previewPosition = null;
      _fingerLocalX = null;
      _fingerLocalY = null;
    });
  }

  double get _effectiveProgress {
    if (widget.duration == Duration.zero) return 0;
    if (_dragging && _previewPosition != null) {
      return (_previewPosition!.inMilliseconds / widget.duration.inMilliseconds)
          .clamp(0.0, 1.0);
    }
    return (widget.position.inMilliseconds / widget.duration.inMilliseconds)
        .clamp(0.0, 1.0);
  }

  ({double left, double top}) _bubbleAnchors(Size boxSize) {
    const bubbleW = 132.0;
    const bubbleH = 38.0;
    final pad = 8.0;

    final xFinger = _fingerLocalX ?? (boxSize.width / 2);
    final yFinger = _fingerLocalY ?? (boxSize.height / 2);

    var left = xFinger - bubbleW / 2;
    left = left.clamp(pad, boxSize.width - bubbleW - pad);

    var top = yFinger - bubbleH - 18;
    top = top.clamp(pad, boxSize.height - bubbleH - pad);

    return (left: left, top: top);
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final boxW = constraints.maxWidth == double.infinity
            ? MediaQuery.sizeOf(context).width
            : constraints.maxWidth;
        final boxH = constraints.maxHeight == double.infinity
            ? MediaQuery.sizeOf(context).height
            : constraints.maxHeight;

        final boxSize = Size(boxW, boxH);

        const barBottom = 12.0;
        final barHeight = _dragging ? 12.0 : 3.8;

        final bubble =
            (!_dragging ||
                _previewPosition == null ||
                widget.duration == Duration.zero)
            ? null
            : _bubbleAnchors(boxSize);

        return Stack(
          fit: StackFit.expand,
          clipBehavior: Clip.none,
          children: [
            Positioned.fill(
              child: GestureDetector(
                key: _hitKey,
                behavior: HitTestBehavior.translucent,
                onDoubleTapDown: widget.onDoubleTapDown,
                onHorizontalDragStart: _onDragStart,
                onHorizontalDragUpdate: _onDragUpdate,
                onHorizontalDragEnd: _onDragEnd,
                child: const SizedBox.expand(),
              ),
            ),
            if (bubble != null)
              Positioned(
                left: bubble.left,
                top: bubble.top,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: 0.55),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: Colors.white24),
                    boxShadow: const [
                      BoxShadow(
                        blurRadius: 18,
                        color: Colors.black45,
                        offset: Offset(0, 8),
                      ),
                    ],
                  ),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                    child: Text(
                      '${_format(_previewPosition!)} / ${_format(widget.duration)}',
                      style: const TextStyle(color: Colors.white, fontSize: 12),
                    ),
                  ),
                ),
              ),
            Positioned(
              left: 20,
              right: 20,
              bottom: barBottom,
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 220),
                curve: Curves.easeOutCubic,
                height: barHeight,
                child: CustomPaint(
                  size: Size(boxSize.width - 40, barHeight),
                  painter: _ProgressBarPainter(
                    progress: _effectiveProgress,
                    radius: barHeight / 2,
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  static String _format(Duration d) {
    final m = d.inMinutes.remainder(60).toString().padLeft(2, '0');
    final s = d.inSeconds.remainder(60).toString().padLeft(2, '0');
    return '$m:$s';
  }
}

class _ProgressBarPainter extends CustomPainter {
  _ProgressBarPainter({required this.progress, required this.radius});

  final double progress;
  final double radius;

  @override
  void paint(Canvas canvas, Size size) {
    final track = RRect.fromRectAndRadius(
      Rect.fromLTWH(0, 0, size.width, size.height),
      Radius.circular(radius),
    );
    canvas.drawRRect(
      track,
      Paint()..color = Colors.white.withValues(alpha: 0.18),
    );

    final w = (size.width * progress).clamp(0.0, size.width);
    final fill = RRect.fromRectAndRadius(
      Rect.fromLTWH(0, 0, w, size.height),
      Radius.circular(radius),
    );
    canvas.drawRRect(
      fill,
      Paint()..color = Colors.white.withValues(alpha: 0.92),
    );
  }

  @override
  bool shouldRepaint(covariant _ProgressBarPainter oldDelegate) =>
      oldDelegate.progress != progress || oldDelegate.radius != radius;
}
