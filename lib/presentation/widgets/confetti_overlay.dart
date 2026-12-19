import 'dart:math' as math;

import 'package:flutter/material.dart';

/// Lightweight confetti celebration drawn with a [CustomPainter].
class ConfettiOverlay extends StatefulWidget {
  const ConfettiOverlay({super.key, this.particleCount = 140, this.duration = const Duration(milliseconds: 3600)});

  final int particleCount;
  final Duration duration;

  @override
  State<ConfettiOverlay> createState() => _ConfettiOverlayState();
}

class _ConfettiOverlayState extends State<ConfettiOverlay> with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(vsync: this, duration: widget.duration)..forward();
  late final List<_Particle> _particles;

  @override
  void initState() {
    super.initState();
    final rnd = math.Random();
    _particles = List.generate(widget.particleCount, (_) => _Particle.random(rnd));
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final palette = [
      scheme.primary,
      scheme.tertiary,
      scheme.secondary,
      const Color(0xFFFFC107),
      const Color(0xFFFF5C8A),
      const Color(0xFF2ED3A5),
    ];
    return IgnorePointer(
      child: RepaintBoundary(
        child: CustomPaint(size: Size.infinite, painter: _ConfettiPainter(_controller, _particles, palette)),
      ),
    );
  }
}

class _Particle {
  _Particle({
    required this.x,
    required this.delay,
    required this.speed,
    required this.drift,
    required this.size,
    required this.colorIndex,
    required this.spin,
    required this.phase,
    required this.isCircle,
  });

  factory _Particle.random(math.Random r) => _Particle(
    x: r.nextDouble(),
    delay: r.nextDouble() * 0.35,
    speed: 0.8 + r.nextDouble() * 0.7,
    drift: (r.nextDouble() - 0.5) * 0.4,
    size: 6 + r.nextDouble() * 7,
    colorIndex: r.nextInt(6),
    spin: (r.nextDouble() - 0.5) * 18,
    phase: r.nextDouble() * math.pi * 2,
    isCircle: r.nextDouble() < 0.3,
  );

  final double x;
  final double delay;
  final double speed;
  final double drift;
  final double size;
  final int colorIndex;
  final double spin;
  final double phase;
  final bool isCircle;
}

class _ConfettiPainter extends CustomPainter {
  _ConfettiPainter(this.animation, this.particles, this.palette) : super(repaint: animation);

  final Animation<double> animation;
  final List<_Particle> particles;
  final List<Color> palette;

  @override
  void paint(Canvas canvas, Size size) {
    final t = animation.value;
    if (t == 0 || t == 1) return;
    final paint = Paint();
    for (final p in particles) {
      final local = ((t - p.delay) / (1 - p.delay)).clamp(0.0, 1.0);
      if (local <= 0) continue;
      final y = (-0.08 + local * p.speed * 1.25) * size.height;
      if (y > size.height + 20) continue;
      final x = (p.x + p.drift * local + math.sin(local * math.pi * 4 + p.phase) * 0.025) * size.width;
      final opacity = local > 0.8 ? (1 - local) / 0.2 : 1.0;
      paint.color = palette[p.colorIndex % palette.length].withValues(alpha: opacity);

      canvas.save();
      canvas.translate(x, y);
      canvas.rotate(p.phase + p.spin * local);
      if (p.isCircle) {
        canvas.drawCircle(Offset.zero, p.size * 0.4, paint);
      } else {
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromCenter(center: Offset.zero, width: p.size, height: p.size * 0.5),
            const Radius.circular(2),
          ),
          paint,
        );
      }
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(_ConfettiPainter old) => false;
}
