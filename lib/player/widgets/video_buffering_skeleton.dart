import 'dart:ui' show lerpDouble;

import 'package:flutter/material.dart';

class VideoBufferingSkeleton extends StatefulWidget {
  const VideoBufferingSkeleton({super.key, this.label = 'MEP'});

  final String label;

  @override
  State<VideoBufferingSkeleton> createState() => _VideoBufferingSkeletonState();
}

class _VideoBufferingSkeletonState extends State<VideoBufferingSkeleton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _shimmer;

  @override
  void initState() {
    super.initState();
    _shimmer = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1800),
    )..repeat();
  }

  @override
  void dispose() {
    _shimmer.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: AnimatedBuilder(
        animation: _shimmer,
        builder: (context, child) {
          final t = _shimmer.value;
          return CustomPaint(
            painter: _SkeletonShimmerPainter(phase: t),
            child: child,
          );
        },
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.movie_filter_rounded,
                size: 56,
                color: Colors.white.withValues(alpha: 0.22),
              ),
              const SizedBox(height: 16),
              Text(
                widget.label,
                style: TextStyle(
                  letterSpacing: 6,
                  fontWeight: FontWeight.w700,
                  fontSize: 18,
                  color: Colors.white.withValues(alpha: 0.35),
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Loading scene…',
                style: TextStyle(
                  fontSize: 13,
                  color: Colors.white.withValues(alpha: 0.28),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SkeletonShimmerPainter extends CustomPainter {
  _SkeletonShimmerPainter({required this.phase});

  final double phase;

  @override
  void paint(Canvas canvas, Size size) {
    final base = Paint()..color = const Color(0xFF121218);
    canvas.drawRect(Offset.zero & size, base);

    final bandW = size.width * 0.55;
    final startX = -bandW + (size.width + bandW * 2) * phase;

    final rect = Rect.fromLTWH(startX, 0, bandW, size.height);
    final gradient = LinearGradient(
      colors: [
        Colors.white.withValues(alpha: 0.0),
        Colors.white.withValues(alpha: 0.06),
        Colors.white.withValues(alpha: 0.14),
        Colors.white.withValues(alpha: 0.06),
        Colors.white.withValues(alpha: 0.0),
      ],
      stops: const [0.0, 0.35, 0.5, 0.65, 1.0],
    );

    final paint = Paint()
      ..shader = gradient.createShader(rect)
      ..blendMode = BlendMode.plus;
    canvas.drawRect(rect, paint);

    final vignette = Paint()
      ..shader = RadialGradient(
        colors: [
          Colors.transparent,
          Colors.black.withValues(alpha: lerpDouble(0.35, 0.55, phase)!),
        ],
        stops: const [0.62, 1.0],
      ).createShader(Offset.zero & size);
    canvas.drawRect(Offset.zero & size, vignette);
  }

  @override
  bool shouldRepaint(covariant _SkeletonShimmerPainter oldDelegate) =>
      oldDelegate.phase != phase;
}
