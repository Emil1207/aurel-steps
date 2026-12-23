import 'dart:math' as math;
import 'package:material_ui/material_ui.dart';
import '../theme.dart';

class ChronoRing extends StatelessWidget {
  final double size;
  final double strokeWidth;
  final double progress; // 0.0 -> 1.0
  final FinishSpec finish;
  final Color trackColor;
  final Color tickColor;
  final Widget? child;

  const ChronoRing({
    super.key,
    required this.size,
    required this.strokeWidth,
    required this.progress,
    required this.finish,
    this.trackColor = const Color(0x18FFFFFF),
    this.tickColor = const Color(0x2EFFFFFF),
    this.child,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        alignment: Alignment.center,
        children: [
          TweenAnimationBuilder<double>(
            tween: Tween<double>(end: progress.clamp(0.0, 1.0)),
            duration: const Duration(milliseconds: 650),
            curve: Curves.easeOutCubic,
            builder: (context, animatedValue, _) {
              return CustomPaint(
                size: Size(size, size),
                painter: _ChronoRingPainter(
                  progress: animatedValue,
                  strokeWidth: strokeWidth,
                  finish: finish,
                  trackColor: trackColor,
                  tickColor: tickColor,
                ),
              );
            },
          ),
          ?child,
        ],
      ),
    );
  }
}

class _ChronoRingPainter extends CustomPainter {
  final double progress;
  final double strokeWidth;
  final FinishSpec finish;
  final Color trackColor;
  final Color tickColor;

  _ChronoRingPainter({
    required this.progress,
    required this.strokeWidth,
    required this.finish,
    required this.trackColor,
    required this.tickColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final tickOuter = size.width / 2 - 1;
    final radius = (size.width - strokeWidth * 2 - 18) / 2;

    // 60 fine horological tick marks
    for (int i = 0; i < 60; i++) {
      final angle = (i * 6 - 90) * math.pi / 180.0;
      final isMajor = i % 5 == 0;
      final len = isMajor ? 6.5 : 3.2;
      final paint = Paint()
        ..color = isMajor ? finish.accent.withValues(alpha: 0.62) : tickColor
        ..strokeWidth = isMajor ? 1.4 : 0.9
        ..strokeCap = StrokeCap.round;

      final p1 = Offset(
        center.dx + math.cos(angle) * (tickOuter - len),
        center.dy + math.sin(angle) * (tickOuter - len),
      );
      final p2 = Offset(
        center.dx + math.cos(angle) * tickOuter,
        center.dy + math.sin(angle) * tickOuter,
      );
      canvas.drawLine(p1, p2, paint);
    }

    // Track ring
    final trackPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..color = trackColor;
    canvas.drawCircle(center, radius, trackPaint);

    // Metallic progress arc
    if (progress > 0.002) {
      final rect = Rect.fromCircle(center: center, radius: radius);
      final sweep = 2 * math.pi * progress;

      final arcPaint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth
        ..strokeCap = StrokeCap.round
        ..shader = SweepGradient(
          startAngle: -math.pi / 2,
          endAngle: 1.5 * math.pi,
          colors: [
            finish.deep,
            finish.accent,
            finish.bright,
            finish.accent,
          ],
          stops: const [0.0, 0.35, 0.72, 1.0],
        ).createShader(rect);

      canvas.drawArc(rect, -math.pi / 2, sweep, false, arcPaint);
    }
  }

  @override
  bool shouldRepaint(covariant _ChronoRingPainter oldDelegate) {
    return oldDelegate.progress != progress ||
        oldDelegate.finish.key != finish.key ||
        oldDelegate.strokeWidth != strokeWidth ||
        oldDelegate.trackColor != trackColor;
  }
}
