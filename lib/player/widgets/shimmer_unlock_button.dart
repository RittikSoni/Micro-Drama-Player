import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';

class ShimmerUnlockButton extends StatefulWidget {
  const ShimmerUnlockButton({super.key, required this.label, this.onPressed});

  final String label;
  final VoidCallback? onPressed;

  @override
  State<ShimmerUnlockButton> createState() => _ShimmerUnlockButtonState();
}

class _ShimmerUnlockButtonState extends State<ShimmerUnlockButton>
    with TickerProviderStateMixin {
  late final AnimationController _sweep;
  late final AnimationController _ambient;
  Timer? _sweepEveryThreeSeconds;

  static const Color _ctaGold = Color(0xFFFFDD88);

  static const Duration _sweepPeriod = Duration(seconds: 3);
  static const Duration _sweepDuration = Duration(milliseconds: 920);

  @override
  void initState() {
    super.initState();

    _sweep = AnimationController(vsync: this, duration: _sweepDuration);
    _ambient = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 18),
    )..repeat();

    WidgetsBinding.instance.addPostFrameCallback((_) => _pulseSweep());
    _sweepEveryThreeSeconds = Timer.periodic(
      _sweepPeriod,
      (_) => _pulseSweep(),
    );
  }

  void _pulseSweep() {
    if (!mounted) return;
    _sweep.forward(from: 0);
  }

  @override
  void dispose() {
    _sweepEveryThreeSeconds?.cancel();
    _sweep.dispose();
    _ambient.dispose();
    super.dispose();
  }

  LinearGradient _ambientGradient(double t) {
    final angle = t * math.pi * 2;
    final begin = Alignment(math.cos(angle) * 0.9, math.sin(angle) * 0.35);
    return LinearGradient(
      begin: begin,
      end: Alignment(-begin.x * 0.5, begin.y * 1.15),
      colors: [
        _ctaGold.withValues(alpha: 0.0),
        Colors.white.withValues(alpha: 0.06),
        Colors.white.withValues(alpha: 0.11),
        Colors.white.withValues(alpha: 0.06),
        _ctaGold.withValues(alpha: 0.0),
      ],
      stops: const [0.35, 0.46, 0.5, 0.54, 0.65],
    );
  }

  LinearGradient _sweepGradient(double raw) {
    final t = Curves.fastOutSlowIn.transform(raw.clamp(0.0, 1.0));
    final begin = Alignment(
      -1.55 + (3.05 * t),
      -0.08 + (0.06 * math.sin(t * math.pi)),
    );

    return LinearGradient(
      begin: begin,
      end: Alignment(begin.x + 0.95, begin.y + 0.12),
      colors: [
        Colors.transparent,
        Colors.white.withValues(alpha: 0.0),
        Colors.white.withValues(alpha: 0.28),
        Colors.white.withValues(alpha: 0.88),
        Colors.white.withValues(alpha: 0.28),
        Colors.white.withValues(alpha: 0.0),
        Colors.transparent,
      ],
      stops: const [0.0, 0.34, 0.43, 0.5, 0.57, 0.66, 1.0],
    );
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: Listenable.merge(<Listenable>[_sweep, _ambient]),
      builder: (context, _) {
        final ambientT = _ambient.value;
        final sweepRaw = _sweep.value;

        final lift = Curves.easeOutCubic.transform(sweepRaw);
        final breathe = 1.0 + 0.006 * math.sin(ambientT * math.pi * 2);
        final pulse = 1.0 + (0.010 * lift);
        final scale = breathe * pulse;

        return SizedBox(
          width: double.infinity,
          child: Transform.scale(
            scale: scale,
            alignment: Alignment.center,
            child: Material(
              elevation: 4 + (2 * lift),
              shadowColor: Colors.black45,
              borderRadius: BorderRadius.circular(14),
              clipBehavior: Clip.antiAlias,
              color: _ctaGold,
              child: InkWell(
                onTap: widget.onPressed ?? () {},
                borderRadius: BorderRadius.circular(14),
                splashColor: Colors.white.withValues(alpha: 0.22),
                highlightColor: Colors.white.withValues(alpha: 0.08),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  child: Stack(
                    alignment: Alignment.center,
                    clipBehavior: Clip.none,
                    children: [
                      Positioned.fill(
                        child: IgnorePointer(
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              gradient: _ambientGradient(ambientT),
                            ),
                          ),
                        ),
                      ),
                      Positioned.fill(
                        child: IgnorePointer(
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              gradient: _sweepGradient(sweepRaw),
                            ),
                          ),
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 14),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.lock_open_rounded,
                              color: Colors.black.withValues(alpha: 0.92),
                            ),
                            const SizedBox(width: 10),
                            Flexible(
                              child: Text(
                                widget.label,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w900,
                                  color: Colors.black,
                                  letterSpacing: 0.25,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
