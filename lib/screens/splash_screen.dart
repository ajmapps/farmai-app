import 'dart:math' as math;

import 'package:flutter/material.dart';

class SplashScreen extends StatefulWidget {
  final VoidCallback onFinished;

  const SplashScreen({
    super.key,
    required this.onFinished,
  });

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with TickerProviderStateMixin {
  late final AnimationController _progressCtrl;
  late final AnimationController _pulseCtrl;
  bool _navigated = false;

  @override
  void initState() {
    super.initState();

    // Exact 6-second splash timeline
    _progressCtrl = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 6),
    )..addStatusListener((status) {
        if (status == AnimationStatus.completed && !_navigated && mounted) {
          _navigated = true;
          widget.onFinished();
        }
      });

    _pulseCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1600),
    )..repeat(reverse: true);

    _progressCtrl.forward();
  }

  @override
  void dispose() {
    _progressCtrl.dispose();
    _pulseCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      body: Container(
        width: double.infinity,
        height: double.infinity,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: isDark
                ? const [
                    Color(0xFF071A10),
                    Color(0xFF0F3D22),
                    Color(0xFF092615),
                  ]
                : const [
                    Color(0xFF1CB34A),
                    Color(0xFF12802B),
                    Color(0xFF0A4F1C),
                  ],
          ),
        ),
        child: SafeArea(
          child: AnimatedBuilder(
            animation: Listenable.merge([_progressCtrl, _pulseCtrl]),
            builder: (context, _) {
              final progress = _progressCtrl.value;
              final introT = (progress / 0.22).clamp(0.0, 1.0);
              final logoScale = Curves.elasticOut.transform(introT);
              final textOpacity = ((progress - 0.10) / 0.22).clamp(0.0, 1.0);
              final pulse = Curves.easeInOut.transform(_pulseCtrl.value);
              final floatY = math.sin(pulse * math.pi) * -7.0;

              return Stack(
                children: [
                  // Soft decorative background glow circles
                  Positioned(
                    top: -70,
                    left: -50,
                    child: Container(
                      width: 240,
                      height: 240,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: const Color(0xFFFFEE58).withValues(alpha: 0.12),
                      ),
                    ),
                  ),
                  Positioned(
                    bottom: -90,
                    right: -60,
                    child: Container(
                      width: 280,
                      height: 280,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: const Color(0xFF86EFAC).withValues(alpha: 0.12),
                      ),
                    ),
                  ),

                  // Center Animated Logo + 3D Title
                  Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Transform.translate(
                          offset: Offset(0, floatY),
                          child: Transform.scale(
                            scale: logoScale,
                            child: Container(
                              width: 132,
                              height: 132,
                              padding: const EdgeInsets.all(6),
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(32),
                                gradient: const LinearGradient(
                                  begin: Alignment.topLeft,
                                  end: Alignment.bottomRight,
                                  colors: [
                                    Color(0xFFFFF59D),
                                    Color(0xFFFFFFFF),
                                    Color(0xFF86EFAC),
                                  ],
                                ),
                                boxShadow: [
                                  BoxShadow(
                                    color: const Color(0xFFFFEE58)
                                        .withValues(alpha: 0.30 + pulse * 0.25),
                                    blurRadius: 28 + pulse * 14,
                                    spreadRadius: 4,
                                  ),
                                  BoxShadow(
                                    color: Colors.black.withValues(alpha: 0.35),
                                    blurRadius: 18,
                                    offset: const Offset(0, 10),
                                  ),
                                ],
                              ),
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(26),
                                child: Image.asset(
                                  'assets/images/app_icon.png',
                                  fit: BoxFit.cover,
                                  errorBuilder: (_, __, ___) => const Center(
                                    child: Text(
                                      '🐓',
                                      style: TextStyle(fontSize: 64),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 24),
                        Opacity(
                          opacity: textOpacity,
                          child: Column(
                            children: [
                              // 3D Extruded Glossy Title
                              RichText(
                                text: TextSpan(
                                  style: TextStyle(
                                    fontSize: 44,
                                    fontWeight: FontWeight.w900,
                                    letterSpacing: 0.5,
                                    shadows: [
                                      const Shadow(
                                        color: Color(0xFF063B14),
                                        offset: Offset(0, 4),
                                        blurRadius: 1,
                                      ),
                                      Shadow(
                                        color: Colors.black
                                            .withValues(alpha: 0.45),
                                        offset: const Offset(0, 7),
                                        blurRadius: 12,
                                      ),
                                    ],
                                  ),
                                  children: const [
                                    TextSpan(
                                      text: 'Farm',
                                      style: TextStyle(color: Colors.white),
                                    ),
                                    TextSpan(
                                      text: 'AI',
                                      style: TextStyle(
                                        color: Color(0xFFFFE042),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 6),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 14,
                                  vertical: 5,
                                ),
                                decoration: BoxDecoration(
                                  color: Colors.black.withValues(alpha: 0.25),
                                  borderRadius: BorderRadius.circular(20),
                                  border: Border.all(
                                    color: const Color(0xFFFFEE58)
                                        .withValues(alpha: 0.65),
                                  ),
                                ),
                                child: const Text(
                                  '100% Halal Poultry, Dairy & Goats',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w700,
                                    letterSpacing: 0.3,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),

                  // Bottom Loading Bar + "Powered By AJM App Labs"
                  Positioned(
                    left: 36,
                    right: 36,
                    bottom: 34,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          height: 10,
                          width: double.infinity,
                          padding: const EdgeInsets.all(2),
                          decoration: BoxDecoration(
                            color: Colors.black.withValues(alpha: 0.28),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: Colors.white.withValues(alpha: 0.35),
                            ),
                          ),
                          child: FractionallySizedBox(
                            alignment: Alignment.centerLeft,
                            widthFactor: progress.clamp(0.02, 1.0),
                            child: Container(
                              decoration: BoxDecoration(
                                gradient: const LinearGradient(
                                  colors: [
                                    Color(0xFFFFEE58),
                                    Color(0xFF4ADE80),
                                  ],
                                ),
                                borderRadius: BorderRadius.circular(10),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 18),
                        Opacity(
                          opacity: ((progress - 0.15) / 0.25).clamp(0.0, 1.0),
                          child: Column(
                            children: [
                              Text(
                                'Powered By AJM App Labs',
                                style: TextStyle(
                                  color: const Color(0xFFFFF59D),
                                  fontSize: 15,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: 0.6,
                                  shadows: [
                                    Shadow(
                                      color:
                                          Colors.black.withValues(alpha: 0.5),
                                      offset: const Offset(0, 2),
                                      blurRadius: 4,
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}
