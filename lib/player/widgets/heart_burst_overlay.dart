import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' show lerpDouble;

import 'package:flutter/material.dart';
import 'package:flutter/physics.dart';

class HeartBurstOverlay extends StatefulWidget {
  const HeartBurstOverlay({
    super.key,
    required this.interactionTick,
    required this.localPosition,
    required this.onFullyIdle,
  });

  final int interactionTick;
  final Offset localPosition;
  final VoidCallback onFullyIdle;

  @override
  State<HeartBurstOverlay> createState() => _HeartBurstOverlayState();
}

enum _Mode { bloom, farewell }

class _HeartBurstOverlayState extends State<HeartBurstOverlay>
    with TickerProviderStateMixin {
  static const double _iconLogicalSize = 92;

  late final AnimationController _spring;
  late final AnimationController _farewell;

  Timer? _linger;

  _Mode _mode = _Mode.bloom;

  Offset _anchor = Offset.zero;

  double _segmentFromScale = 1;
  double _segmentFromOpacity = 1;

  double _lastBloomScale = 0.55;
  double _lastBloomOpacity = 0;

  bool _chainBloomAfterFarewell = false;

  double _smoothstep(double edge0, double edge1, double x) {
    final t = ((x - edge0) / (edge1 - edge0)).clamp(0.0, 1.0);
    return t * t * (3.0 - 2.0 * t);
  }

  @override
  void initState() {
    super.initState();

    _anchor = widget.localPosition;

    _spring = AnimationController.unbounded(vsync: this)..addListener(_mark);
    _spring.addStatusListener(_onSpringStatus);

    _farewell = AnimationController(vsync: this)
      ..addListener(_mark)
      ..addStatusListener(_onFarewellStatus);

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _beginBloomCycle();
    });
  }

  @override
  void didUpdateWidget(covariant HeartBurstOverlay oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.interactionTick != oldWidget.interactionTick) {
      _supersede(widget.localPosition);
    }
  }

  @override
  void dispose() {
    _linger?.cancel();
    _spring.dispose();
    _farewell.dispose();
    super.dispose();
  }

  void _mark() {
    if (mounted) setState(() {});
  }

  double _springScale(double v) {
    final x = v.clamp(0.0, 1.65);
    final shaped = Curves.easeOutCubic.transform(_smoothstep(0.0, 0.95, x));
    return (0.26 + shaped * 1.02).clamp(0.26, 1.30);
  }

  double _springOpacity(double v) {
    final o = _smoothstep(0.05, 0.78, v.clamp(0.0, 1.35));
    return Curves.easeOutQuart.transform(o);
  }

  void _beginBloomCycle() {
    _linger?.cancel();
    _farewell.stop();
    _farewell.reset();

    _mode = _Mode.bloom;
    _anchor = widget.localPosition;

    _spring
      ..stop()
      ..value = 0;

    final sim = SpringSimulation(
      const SpringDescription(mass: 1.45, stiffness: 86, damping: 15.2),
      0,
      1,
      19,
    );

    _spring.animateWith(sim);
  }

  void _kickoffFarewell(
    Duration duration, {
    Curve segmentCurve = Curves.easeIn,
  }) {
    _linger?.cancel();
    _spring.stop();

    if (_mode == _Mode.bloom) {
      _segmentFromScale = _lastBloomScale;
      _segmentFromOpacity = _lastBloomOpacity;
    } else {
      final tPrev = segmentCurve.transform(_farewell.value.clamp(0.0, 1.0));
      _segmentFromScale = lerpDouble(_segmentFromScale, 0.86, tPrev)!;
      _segmentFromOpacity = lerpDouble(_segmentFromOpacity, 0, tPrev)!;
    }

    _mode = _Mode.farewell;

    _farewell
      ..stop()
      ..duration = duration
      ..forward(from: 0);
  }

  void _onSpringStatus(AnimationStatus status) {
    if (!mounted || _mode != _Mode.bloom) return;
    if (status != AnimationStatus.completed) return;

    _linger?.cancel();
    _linger = Timer(const Duration(milliseconds: 280), () {
      if (!mounted || _mode != _Mode.bloom) return;
      _kickoffFarewell(const Duration(milliseconds: 840));
    });
  }

  void _onFarewellStatus(AnimationStatus status) {
    if (!mounted || status != AnimationStatus.completed) return;

    if (_chainBloomAfterFarewell) {
      _chainBloomAfterFarewell = false;

      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        _beginBloomCycle();
      });
      return;
    }

    widget.onFullyIdle();
  }

  void _supersede(Offset anchor) {
    _anchor = anchor;
    _chainBloomAfterFarewell = true;
    _kickoffFarewell(
      const Duration(milliseconds: 210),
      segmentCurve: Curves.easeInOutCubic,
    );
  }

  @override
  Widget build(BuildContext context) {
    late final double scale;
    late final double opacity;

    if (_mode == _Mode.bloom) {
      final v = _spring.value;
      scale = _springScale(v);
      opacity = _springOpacity(v).clamp(0.0, 1.0);
      _lastBloomScale = scale;
      _lastBloomOpacity = opacity;
    } else {
      final u = _farewell.value.clamp(0.0, 1.0);

      final tScale = Curves.easeInOutCubic.transform(u);
      final tOpacity = Curves.easeOutQuart.transform(u);
      scale = lerpDouble(_segmentFromScale, 0.90, tScale)!;
      opacity = lerpDouble(_segmentFromOpacity, 0, tOpacity)!;
    }

    final wobble = _mode == _Mode.bloom
        ? 0.022 * math.sin(_spring.value.clamp(0.0, 1.15) * math.pi)
        : 0.0;

    return Positioned(
      left: _anchor.dx - _iconLogicalSize / 2,
      top: _anchor.dy - _iconLogicalSize / 2,
      child: Opacity(
        opacity: opacity.clamp(0.0, 1.0),
        child: Transform.rotate(
          angle: wobble,
          child: Transform.scale(
            scale: scale,
            alignment: Alignment.center,
            child: Icon(
              Icons.favorite_rounded,
              size: _iconLogicalSize,
              color: const Color(0xFFFF3352).withValues(alpha: 0.98),
              shadows: const [
                Shadow(
                  blurRadius: 28,
                  color: Color(0x59000000),
                  offset: Offset(0, 11),
                ),
                Shadow(
                  blurRadius: 16,
                  color: Color(0x33000000),
                  offset: Offset(0, 4),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
