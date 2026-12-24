import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../models/livestock_models.dart';

/// Animated custom illustration card for each 100% Halal livestock species.
class AnimatedAnimalIllustration extends StatefulWidget {
  final LivestockProfile profile;
  final double size;
  final int staggerIndex;

  const AnimatedAnimalIllustration({
    super.key,
    required this.profile,
    this.size = 76,
    this.staggerIndex = 0,
  });

  @override
  State<AnimatedAnimalIllustration> createState() =>
      _AnimatedAnimalIllustrationState();
}

class _AnimatedAnimalIllustrationState extends State<AnimatedAnimalIllustration>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: Duration(milliseconds: 2200 + (widget.staggerIndex * 180)),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        final t = Curves.easeInOut.transform(_controller.value);
        final floatY = math.sin(t * math.pi) * -4.0;
        final scale = 1.0 + (t * 0.04);

        return SizedBox(
          width: widget.size,
          height: widget.size,
          child: Stack(
            alignment: Alignment.center,
            children: [
              CustomPaint(
                size: Size(widget.size, widget.size),
                painter: _AuraPainter(
                  primaryColor: widget.profile.primaryColor,
                  accentColor: widget.profile.accentColor,
                  pulse: t,
                ),
              ),
              Transform.translate(
                offset: Offset(0, floatY),
                child: Transform.scale(
                  scale: scale,
                  child: Text(
                    widget.profile.emoji,
                    style: TextStyle(fontSize: widget.size * 0.48),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _AuraPainter extends CustomPainter {
  final Color primaryColor;
  final Color accentColor;
  final double pulse;

  _AuraPainter({
    required this.primaryColor,
    required this.accentColor,
    required this.pulse,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final baseRadius = size.width * 0.44;

    // Soft outer glowing halo
    final haloPaint = Paint()
      ..color = primaryColor.withValues(alpha: 0.10 + pulse * 0.08)
      ..style = PaintingStyle.fill;
    canvas.drawCircle(center, baseRadius + 3 + (pulse * 3), haloPaint);

    // Inner circular backdrop
    final bgPaint = Paint()
      ..shader = RadialGradient(
        colors: [
          Colors.white,
          accentColor,
        ],
        stops: const [0.15, 1.0],
      ).createShader(Rect.fromCircle(center: center, radius: baseRadius));
    canvas.drawCircle(center, baseRadius, bgPaint);

    // Subtle geometric border ring
    final ringPaint = Paint()
      ..color = primaryColor.withValues(alpha: 0.35)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6;
    canvas.drawCircle(center, baseRadius, ringPaint);
  }

  @override
  bool shouldRepaint(covariant _AuraPainter oldDelegate) =>
      oldDelegate.pulse != pulse ||
      oldDelegate.primaryColor != primaryColor;
}

/// Custom-painted animated egg hatching progress indicator.
class AnimatedEggIncubator extends StatefulWidget {
  final double progress;
  final int currentDay;
  final int totalDays;
  final HatchStage stage;
  final Color accentColor;
  final double size;

  const AnimatedEggIncubator({
    super.key,
    required this.progress,
    required this.currentDay,
    required this.totalDays,
    required this.stage,
    required this.accentColor,
    this.size = 96,
  });

  @override
  State<AnimatedEggIncubator> createState() => _AnimatedEggIncubatorState();
}

class _AnimatedEggIncubatorState extends State<AnimatedEggIncubator>
    with SingleTickerProviderStateMixin {
  late final AnimationController _wobbleController;

  @override
  void initState() {
    super.initState();
    _wobbleController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _wobbleController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isExcited = widget.stage == HatchStage.lockdown ||
        widget.stage == HatchStage.hatchDay;

    return AnimatedBuilder(
      animation: _wobbleController,
      builder: (context, child) {
        final t = Curves.easeInOut.transform(_wobbleController.value);
        final angle = (t - 0.5) * (isExcited ? 0.16 : 0.05);

        return SizedBox(
          width: widget.size,
          height: widget.size,
          child: CustomPaint(
            painter: _EggRingPainter(
              progress: widget.progress,
              accentColor: widget.accentColor,
              trackColor: widget.accentColor.withValues(alpha: 0.16),
              eggAngle: angle,
              showCrack: widget.stage == HatchStage.hatchDay ||
                  widget.stage == HatchStage.completed,
            ),
            child: Align(
              alignment: const Alignment(0, 0.25),
              child: Text(
                '${widget.currentDay}/${widget.totalDays}',
                style: TextStyle(
                  fontWeight: FontWeight.w800,
                  fontSize: widget.size * 0.145,
                  color: const Color(0xFF3E2723),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _EggRingPainter extends CustomPainter {
  final double progress;
  final Color accentColor;
  final Color trackColor;
  final double eggAngle;
  final bool showCrack;

  _EggRingPainter({
    required this.progress,
    required this.accentColor,
    required this.trackColor,
    required this.eggAngle,
    required this.showCrack,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width * 0.43;

    // Progress track
    final trackPaint = Paint()
      ..color = trackColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 7.5
      ..strokeCap = StrokeCap.round;
    canvas.drawCircle(center, radius, trackPaint);

    // Active progress arc
    final arcPaint = Paint()
      ..color = accentColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 7.5
      ..strokeCap = StrokeCap.round;
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      -math.pi / 2,
      math.pi * 2 * progress.clamp(0.0, 1.0),
      false,
      arcPaint,
    );

    // Wobbling custom egg shape inside the ring
    canvas.save();
    canvas.translate(center.dx, center.dy + 2);
    canvas.rotate(eggAngle);

    final eggHeight = size.height * 0.56;
    final eggWidth = size.width * 0.42;

    final eggPath = Path()
      ..moveTo(0, -eggHeight * 0.52)
      ..cubicTo(
        eggWidth * 0.52,
        -eggHeight * 0.48,
        eggWidth * 0.62,
        eggHeight * 0.12,
        eggWidth * 0.48,
        eggHeight * 0.34,
      )
      ..cubicTo(
        eggWidth * 0.36,
        eggHeight * 0.52,
        -eggWidth * 0.36,
        eggHeight * 0.52,
        -eggWidth * 0.48,
        eggHeight * 0.34,
      )
      ..cubicTo(
        -eggWidth * 0.62,
        eggHeight * 0.12,
        -eggWidth * 0.52,
        -eggHeight * 0.48,
        0,
        -eggHeight * 0.52,
      )
      ..close();

    final eggFill = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [
          Color(0xFFFFFBEB),
          Color(0xFFFDE68A),
          Color(0xFFF59E0B),
        ],
        stops: [0.0, 0.55, 1.0],
      ).createShader(Rect.fromCenter(
        center: Offset.zero,
        width: eggWidth,
        height: eggHeight,
      ));
    canvas.drawPath(eggPath, eggFill);

    final eggStroke = Paint()
      ..color = const Color(0xFFB45309).withValues(alpha: 0.45)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4;
    canvas.drawPath(eggPath, eggStroke);

    // Cute crack line on hatch day
    if (showCrack) {
      final crackPaint = Paint()
        ..color = const Color(0xFF78350F)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.8
        ..strokeJoin = StrokeJoin.round;
      final crack = Path()
        ..moveTo(-eggWidth * 0.36, -eggHeight * 0.04)
        ..lineTo(-eggWidth * 0.14, -eggHeight * 0.14)
        ..lineTo(0, -eggHeight * 0.02)
        ..lineTo(eggWidth * 0.18, -eggHeight * 0.14)
        ..lineTo(eggWidth * 0.36, -eggHeight * 0.03);
      canvas.drawPath(crack, crackPaint);
    }

    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _EggRingPainter oldDelegate) =>
      oldDelegate.progress != progress ||
      oldDelegate.eggAngle != eggAngle ||
      oldDelegate.showCrack != showCrack ||
      oldDelegate.accentColor != accentColor;
}
