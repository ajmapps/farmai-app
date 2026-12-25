import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _OnboardSlide {
  final String imagePath;
  final String fallbackEmoji;
  final String badgeText;
  final String titleLine1;
  final String titleLine2;
  final String subtitle;
  final List<Color> bgGradient;
  final Color accentColor;
  final Color shadowColor;

  const _OnboardSlide({
    required this.imagePath,
    required this.fallbackEmoji,
    required this.badgeText,
    required this.titleLine1,
    required this.titleLine2,
    required this.subtitle,
    required this.bgGradient,
    required this.accentColor,
    required this.shadowColor,
  });
}

class OnboardingScreen extends StatefulWidget {
  final VoidCallback onComplete;

  const OnboardingScreen({
    super.key,
    required this.onComplete,
  });

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen>
    with SingleTickerProviderStateMixin {
  final PageController _pageCtrl = PageController();
  late final AnimationController _floatCtrl;
  int _currentIndex = 0;

  static const List<_OnboardSlide> _slides = [
    _OnboardSlide(
      imagePath: 'assets/images/onboard_1.png',
      fallbackEmoji: '🐄',
      badgeText: '100% HALAL LIVESTOCK',
      titleLine1: 'Smart Care For',
      titleLine2: 'Your Happy Farm',
      subtitle:
          'Manage hens, roosters, goats, cows, sheep, buffaloes & ducks in one colorful 3D dashboard.',
      bgGradient: [Color(0xFF0EA5E9), Color(0xFF22C55E), Color(0xFF14532D)],
      accentColor: Color(0xFFFFEE58),
      shadowColor: Color(0xFF052E16),
    ),
    _OnboardSlide(
      imagePath: 'assets/images/onboard_2.png',
      fallbackEmoji: '🐣',
      badgeText: '21-DAY HATCH TRACKER',
      titleLine1: 'Track Every Egg',
      titleLine2: 'To Hatch Day',
      subtitle:
          'Live animated incubator ring with daily temperature, humidity, candling & Day-18 lockdown alerts.',
      bgGradient: [Color(0xFFF59E0B), Color(0xFFD97706), Color(0xFF78350F)],
      accentColor: Color(0xFFFEF08A),
      shadowColor: Color(0xFF451A03),
    ),
    _OnboardSlide(
      imagePath: 'assets/images/onboard_3.png',
      fallbackEmoji: '🤖',
      badgeText: '15 LANGUAGES • CLOUD SYNC',
      titleLine1: 'Ask DeepSeek',
      titleLine2: 'AI Vet Anytime',
      subtitle:
          'Short, plain, smart answers in your own language with full RTL support & private Back4App account sync.',
      bgGradient: [Color(0xFF0284C7), Color(0xFF0F766E), Color(0xFF064E3B)],
      accentColor: Color(0xFF86EFAC),
      shadowColor: Color(0xFF022C22),
    ),
  ];

  @override
  void initState() {
    super.initState();
    _floatCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2200),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _pageCtrl.dispose();
    _floatCtrl.dispose();
    super.dispose();
  }

  Future<void> _finish() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('farmai_onboarding_done_v2', true);
    if (mounted) widget.onComplete();
  }

  void _next() {
    if (_currentIndex < _slides.length - 1) {
      _pageCtrl.nextPage(
        duration: const Duration(milliseconds: 420),
        curve: Curves.easeOutCubic,
      );
    } else {
      _finish();
    }
  }

  @override
  Widget build(BuildContext context) {
    final active = _slides[_currentIndex];
    final isLast = _currentIndex == _slides.length - 1;

    return Scaffold(
      body: AnimatedContainer(
        duration: const Duration(milliseconds: 480),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: active.bgGradient,
          ),
        ),
        child: SafeArea(
          child: Column(
            children: [
              // Top Skip Pill
              Padding(
                padding: const EdgeInsets.fromLTRB(18, 12, 18, 0),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.black.withValues(alpha: 0.22),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: Colors.white.withValues(alpha: 0.35),
                        ),
                      ),
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text('🐓', style: TextStyle(fontSize: 14)),
                          SizedBox(width: 6),
                          Text(
                            'FarmAI',
                            style: TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w900,
                              fontSize: 13,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const Spacer(),
                    if (!isLast)
                      TextButton(
                        onPressed: _finish,
                        style: TextButton.styleFrom(
                          backgroundColor: Colors.white.withValues(alpha: 0.20),
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 8,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(20),
                          ),
                        ),
                        child: const Text(
                          'Skip',
                          style: TextStyle(fontWeight: FontWeight.w800),
                        ),
                      ),
                  ],
                ),
              ),

              // Swipeable 3D Slides
              Expanded(
                child: PageView.builder(
                  controller: _pageCtrl,
                  itemCount: _slides.length,
                  onPageChanged: (idx) => setState(() => _currentIndex = idx),
                  itemBuilder: (context, index) {
                    final slide = _slides[index];
                    return AnimatedBuilder(
                      animation: _floatCtrl,
                      builder: (context, _) {
                        final t =
                            Curves.easeInOut.transform(_floatCtrl.value);
                        final floatY = math.sin(t * math.pi) * -10.0;
                        final pulse = 0.96 + (t * 0.05);

                        return Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 22),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              // Floating 3D Transparent Illustration with Glow
                              SizedBox(
                                height: 270,
                                child: Stack(
                                  alignment: Alignment.center,
                                  children: [
                                    Transform.scale(
                                      scale: pulse,
                                      child: Container(
                                        width: 230,
                                        height: 230,
                                        decoration: BoxDecoration(
                                          shape: BoxShape.circle,
                                          gradient: RadialGradient(
                                            colors: [
                                              Colors.white
                                                  .withValues(alpha: 0.42),
                                              slide.accentColor
                                                  .withValues(alpha: 0.14),
                                              Colors.transparent,
                                            ],
                                          ),
                                        ),
                                      ),
                                    ),
                                    Transform.translate(
                                      offset: Offset(0, floatY),
                                      child: Image.asset(
                                        slide.imagePath,
                                        height: 258,
                                        fit: BoxFit.contain,
                                        errorBuilder: (_, __, ___) => Text(
                                          slide.fallbackEmoji,
                                          style: const TextStyle(fontSize: 120),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 16),

                              // Glossy Pill Badge
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 14,
                                  vertical: 6,
                                ),
                                decoration: BoxDecoration(
                                  color: Colors.black.withValues(alpha: 0.25),
                                  borderRadius: BorderRadius.circular(24),
                                  border: Border.all(
                                    color: slide.accentColor,
                                    width: 1.5,
                                  ),
                                ),
                                child: Text(
                                  slide.badgeText,
                                  style: TextStyle(
                                    color: slide.accentColor,
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w900,
                                    letterSpacing: 0.8,
                                  ),
                                ),
                              ),
                              const SizedBox(height: 14),

                              // 3D Extruded Animated Title
                              Transform.translate(
                                offset: Offset(0, floatY * 0.25),
                                child: Column(
                                  children: [
                                    Text(
                                      slide.titleLine1,
                                      textAlign: TextAlign.center,
                                      style: TextStyle(
                                        fontSize: 32,
                                        fontWeight: FontWeight.w900,
                                        height: 1.05,
                                        color: Colors.white,
                                        shadows: [
                                          Shadow(
                                            color: slide.shadowColor,
                                            offset: const Offset(0, 4),
                                            blurRadius: 1,
                                          ),
                                          Shadow(
                                            color: Colors.black
                                                .withValues(alpha: 0.35),
                                            offset: const Offset(0, 8),
                                            blurRadius: 12,
                                          ),
                                        ],
                                      ),
                                    ),
                                    Text(
                                      slide.titleLine2,
                                      textAlign: TextAlign.center,
                                      style: TextStyle(
                                        fontSize: 34,
                                        fontWeight: FontWeight.w900,
                                        height: 1.08,
                                        color: slide.accentColor,
                                        shadows: [
                                          Shadow(
                                            color: slide.shadowColor,
                                            offset: const Offset(0, 4),
                                            blurRadius: 1,
                                          ),
                                          Shadow(
                                            color: Colors.black
                                                .withValues(alpha: 0.38),
                                            offset: const Offset(0, 8),
                                            blurRadius: 12,
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 14),

                              // Crisp Subtitle Card
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 16,
                                  vertical: 12,
                                ),
                                decoration: BoxDecoration(
                                  color: Colors.black.withValues(alpha: 0.20),
                                  borderRadius: BorderRadius.circular(18),
                                ),
                                child: Text(
                                  slide.subtitle,
                                  textAlign: TextAlign.center,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 14,
                                    height: 1.45,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        );
                      },
                    );
                  },
                ),
              ),

              // Bottom Progress Dots + Glossy 3D CTA Button
              Padding(
                padding: const EdgeInsets.fromLTRB(22, 10, 22, 24),
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: List.generate(_slides.length, (idx) {
                        final selected = idx == _currentIndex;
                        return AnimatedContainer(
                          duration: const Duration(milliseconds: 260),
                          margin: const EdgeInsets.symmetric(horizontal: 4),
                          width: selected ? 30 : 10,
                          height: 10,
                          decoration: BoxDecoration(
                            color: selected
                                ? active.accentColor
                                : Colors.white.withValues(alpha: 0.38),
                            borderRadius: BorderRadius.circular(10),
                          ),
                        );
                      }),
                    ),
                    const SizedBox(height: 18),
                    GestureDetector(
                      onTap: _next,
                      child: Container(
                        height: 56,
                        width: double.infinity,
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [
                              Color(0xFF5CE639),
                              Color(0xFF149E1D),
                              Color(0xFF0A6E12),
                            ],
                          ),
                          borderRadius: BorderRadius.circular(30),
                          border: Border.all(
                            color: const Color(0xFFD9FF8C),
                            width: 2.5,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.32),
                              blurRadius: 12,
                              offset: const Offset(0, 6),
                            ),
                          ],
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              isLast ? 'Get Started' : 'Next',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 18,
                                fontWeight: FontWeight.w900,
                                shadows: [
                                  Shadow(
                                    color: Colors.black.withValues(alpha: 0.4),
                                    offset: const Offset(0, 1.5),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 8),
                            Icon(
                              isLast
                                  ? Icons.rocket_launch_rounded
                                  : Icons.arrow_forward_rounded,
                              color: Colors.white,
                            ),
                          ],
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
    );
  }
}
