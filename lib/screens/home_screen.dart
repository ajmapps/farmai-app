import 'package:flutter/material.dart';

import '../l10n/app_translations.dart';
import '../models/livestock_models.dart';
import '../models/user_model.dart';

class HomeScreen extends StatefulWidget {
  final String languageCode;
  final FarmUser? user;
  final VoidCallback onOpenSettings;
  final VoidCallback onOpenLanguagePicker;
  final VoidCallback onOpenAuth;
  final VoidCallback onOpenProfile;
  final void Function(String animalKey, String? starterPrompt) onAskAI;
  final VoidCallback onOpenEggTracker;

  const HomeScreen({
    super.key,
    required this.languageCode,
    required this.user,
    required this.onOpenSettings,
    required this.onOpenLanguagePicker,
    required this.onOpenAuth,
    required this.onOpenProfile,
    required this.onAskAI,
    required this.onOpenEggTracker,
  });

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  bool _showAllAnimals = false;

  String _tr(String key) => AppTranslations.t(widget.languageCode, key);

  String _assetForAnimal(String key) => 'assets/images/$key.png';

  List<Color> _cardGradient(String key) {
    switch (key) {
      case 'hen':
        return const [Color(0xFFFFF8D6), Color(0xFFFFD54F)];
      case 'rooster':
        return const [Color(0xFFE0F4FF), Color(0xFF60B8FF)];
      case 'goat':
        return const [Color(0xFFF3E8FF), Color(0xFFC084FC)];
      case 'cow':
        return const [Color(0xFFE6FDE4), Color(0xFF70DB68)];
      case 'sheep':
        return const [Color(0xFFFFE4EC), Color(0xFFF9A8D4)];
      case 'buffalo':
        return const [Color(0xFFE2E8F0), Color(0xFF94A3B8)];
      case 'duck':
        return const [Color(0xFFE0F2FE), Color(0xFF38BDF8)];
      default:
        return const [Color(0xFFFFF8D6), Color(0xFFFFD54F)];
    }
  }

  Color _cardBorderColor(String key) {
    switch (key) {
      case 'hen':
        return const Color(0xFFF59E0B);
      case 'rooster':
        return const Color(0xFF0284C7);
      case 'goat':
        return const Color(0xFF9333EA);
      case 'cow':
        return const Color(0xFF16A34A);
      case 'sheep':
        return const Color(0xFFDB2777);
      case 'buffalo':
        return const Color(0xFF475569);
      case 'duck':
        return const Color(0xFF0369A1);
      default:
        return const Color(0xFFF59E0B);
    }
  }

  Color _cardButtonColor(String key) {
    switch (key) {
      case 'hen':
        return const Color(0xFF16A34A);
      case 'rooster':
        return const Color(0xFF0284C7);
      case 'goat':
        return const Color(0xFF7C3AED);
      case 'cow':
        return const Color(0xFF15803D);
      case 'sheep':
        return const Color(0xFFDB2777);
      case 'buffalo':
        return const Color(0xFF334155);
      case 'duck':
        return const Color(0xFF0284C7);
      default:
        return const Color(0xFF16A34A);
    }
  }

  void _showCareScheduleSheet() {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        final isDark = Theme.of(ctx).brightness == Brightness.dark;
        return Container(
          decoration: BoxDecoration(
            color: isDark ? const Color(0xFF15241B) : Colors.white,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
          ),
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 26),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 44,
                  height: 5,
                  decoration: BoxDecoration(
                    color: Colors.grey.shade400,
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              const Text(
                'Daily Halal Farm Care Schedule',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 12),
              const _ScheduleRow(
                time: '06:30 AM',
                task: 'Fresh water, clean feeders & morning flock check',
                icon: Icons.wb_sunny_rounded,
                color: Color(0xFFF59E0B),
              ),
              const _ScheduleRow(
                time: '12:00 PM',
                task: 'Shade, cool water & egg collection (turn incubator eggs)',
                icon: Icons.egg_rounded,
                color: Color(0xFF0284C7),
              ),
              const _ScheduleRow(
                time: '05:30 PM',
                task: 'Evening green fodder, milking hygiene & coop lockdown',
                icon: Icons.nightlight_round,
                color: Color(0xFF15803D),
              ),
            ],
          ),
        );
      },
    );
  }

  void _showAnimalSheet(LivestockProfile profile) {
    final name = _tr(profile.key);
    final borderColor = _cardBorderColor(profile.key);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        return Container(
          decoration: BoxDecoration(
            color: isDark ? const Color(0xFF15241B) : Colors.white,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
          ),
          padding: const EdgeInsets.fromLTRB(22, 12, 22, 28),
          child: SafeArea(
            top: false,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 44,
                  height: 5,
                  decoration: BoxDecoration(
                    color: Colors.grey.shade400,
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                const SizedBox(height: 14),
                Container(
                  width: 112,
                  height: 112,
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: LinearGradient(
                      colors: _cardGradient(profile.key),
                    ),
                    border: Border.all(color: borderColor, width: 2.5),
                  ),
                  child: Image.asset(
                    _assetForAnimal(profile.key),
                    fit: BoxFit.contain,
                    gaplessPlayback: true,
                    errorBuilder: (_, __, ___) => Center(
                      child: Text(
                        profile.emoji,
                        style: const TextStyle(fontSize: 52),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  name,
                  style: const TextStyle(
                    fontSize: 23,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: _MetricPill(
                        icon: Icons.thermostat_rounded,
                        label: _tr('normal_temp'),
                        value: profile.normalTempRange,
                        color: borderColor,
                      ),
                    ),
                    if (profile.canHatchEggs) ...[
                      const SizedBox(width: 10),
                      Expanded(
                        child: _MetricPill(
                          icon: Icons.egg_rounded,
                          label: _tr('hatch_days_label'),
                          value: '${profile.incubationDays} ${_tr('days')}',
                          color: const Color(0xFFD97706),
                        ),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 12),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: borderColor.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Text(
                    _tr(profile.housingTipKey),
                    style: const TextStyle(fontSize: 13.5, height: 1.45),
                  ),
                ),
                const SizedBox(height: 18),
                Row(
                  children: [
                    if (profile.canHatchEggs) ...[
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () {
                            Navigator.pop(ctx);
                            widget.onOpenEggTracker();
                          },
                          icon: const Icon(Icons.timer_rounded),
                          label: Text(_tr('tab_hatch')),
                          style: OutlinedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(vertical: 14),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                    ],
                    Expanded(
                      child: FilledButton.icon(
                        onPressed: () {
                          Navigator.pop(ctx);
                          widget.onAskAI(profile.key, null);
                        },
                        icon: const Icon(Icons.auto_awesome_rounded),
                        label: Text('${_tr('ask_ai_about')} $name'),
                        style: FilledButton.styleFrom(
                          backgroundColor: _cardButtonColor(profile.key),
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final lang = AppTranslations.getLanguage(widget.languageCode);
    final user = widget.user;
    final avatarBytes = user?.profileImageBytes;
    final visibleAnimals = _showAllAnimals
        ? kHalalLivestock
        : kHalalLivestock.take(4).toList();

    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: isDark
              ? const [Color(0xFF0E2115), Color(0xFF102A1A)]
              : const [Color(0xFF79C93E), Color(0xFF5FB82F), Color(0xFF7BD344)],
        ),
      ),
      child: SingleChildScrollView(
        padding: const EdgeInsets.only(bottom: 14),
        child: Column(
          children: [
            // === TOP HERO BANNER ===
            SizedBox(
              height: 302,
              width: double.infinity,
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  Positioned.fill(
                    bottom: 24,
                    child: ClipRRect(
                      borderRadius: const BorderRadius.vertical(
                        bottom: Radius.circular(22),
                      ),
                      child: Image.asset(
                        'assets/images/hero_bg.png',
                        fit: BoxFit.cover,
                        alignment: Alignment.topCenter,
                        gaplessPlayback: true,
                        errorBuilder: (_, __, ___) => Container(
                          decoration: const BoxDecoration(
                            gradient: LinearGradient(
                              colors: [Color(0xFF38BDF8), Color(0xFF4ADE80)],
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),

                  // Clean Top Scrim so status bar & FarmAI logo stay razor sharp
                  Positioned(
                    top: 0,
                    left: 0,
                    right: 0,
                    height: 112,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            Colors.black.withValues(alpha: 0.34),
                            Colors.transparent,
                          ],
                        ),
                      ),
                    ),
                  ),

                  // Floating Top Bar (Barn Logo + Language Pill + Settings Gear)
                  Positioned(
                    top: 0,
                    left: 0,
                    right: 0,
                    child: SafeArea(
                      bottom: false,
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(12, 4, 12, 0),
                        child: Row(
                          children: [
                            Container(
                              width: 42,
                              height: 42,
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                  color: Colors.white,
                                  width: 2,
                                ),
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.black.withValues(alpha: 0.28),
                                    blurRadius: 6,
                                    offset: const Offset(0, 3),
                                  ),
                                ],
                              ),
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(10),
                                child: Image.asset(
                                  'assets/images/app_icon.png',
                                  fit: BoxFit.cover,
                                  gaplessPlayback: true,
                                  errorBuilder: (_, __, ___) => const Center(
                                    child: Text('🐓'),
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                RichText(
                                  text: TextSpan(
                                    style: TextStyle(
                                      fontSize: 22,
                                      fontWeight: FontWeight.w900,
                                      height: 1.0,
                                      shadows: [
                                        Shadow(
                                          color: Colors.black
                                              .withValues(alpha: 0.78),
                                          offset: const Offset(0, 2),
                                          blurRadius: 4,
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
                                Text(
                                  'Ajm Apps',
                                  style: TextStyle(
                                    fontSize: 10.5,
                                    fontWeight: FontWeight.w800,
                                    color: Colors.white,
                                    shadows: [
                                      Shadow(
                                        color: Colors.black
                                            .withValues(alpha: 0.85),
                                        offset: const Offset(0, 1),
                                        blurRadius: 3,
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                            const Spacer(),
                            GestureDetector(
                              onTap: widget.onOpenLanguagePicker,
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 6,
                                ),
                                decoration: BoxDecoration(
                                  color: Colors.white.withValues(alpha: 0.95),
                                  borderRadius: BorderRadius.circular(22),
                                  border: Border.all(
                                    color: const Color(0xFF0284C7)
                                        .withValues(alpha: 0.3),
                                  ),
                                  boxShadow: [
                                    BoxShadow(
                                      color:
                                          Colors.black.withValues(alpha: 0.2),
                                      blurRadius: 6,
                                      offset: const Offset(0, 2),
                                    ),
                                  ],
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Text(
                                      lang.flag,
                                      style: const TextStyle(fontSize: 15),
                                    ),
                                    const SizedBox(width: 4),
                                    Text(
                                      lang.code.split('_').first.toUpperCase(),
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w900,
                                        fontSize: 12,
                                        color: Color(0xFF0F172A),
                                      ),
                                    ),
                                    const Icon(
                                      Icons.arrow_drop_down_rounded,
                                      size: 18,
                                      color: Color(0xFF0F172A),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            GestureDetector(
                              onTap: widget.onOpenSettings,
                              child: Container(
                                width: 38,
                                height: 38,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  gradient: const LinearGradient(
                                    begin: Alignment.topCenter,
                                    end: Alignment.bottomCenter,
                                    colors: [
                                      Color(0xFF0C4A6E),
                                      Color(0xFF082F49),
                                    ],
                                  ),
                                  border: Border.all(
                                    color: Colors.white.withValues(alpha: 0.85),
                                    width: 1.5,
                                  ),
                                  boxShadow: [
                                    BoxShadow(
                                      color: Colors.black
                                          .withValues(alpha: 0.3),
                                      blurRadius: 6,
                                      offset: const Offset(0, 2),
                                    ),
                                  ],
                                ),
                                child: const Icon(
                                  Icons.settings_rounded,
                                  color: Colors.white,
                                  size: 21,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),

                  // Logged-in User Profile Pill — Zero-flicker cached ClipOval avatar!
                  PositionedDirectional(
                    top: 84,
                    start: 12,
                    child: GestureDetector(
                      onTap: user != null
                          ? widget.onOpenProfile
                          : widget.onOpenAuth,
                      child: Container(
                        padding: const EdgeInsets.fromLTRB(3, 3, 11, 3),
                        decoration: BoxDecoration(
                          color: Colors.black.withValues(alpha: 0.62),
                          borderRadius: BorderRadius.circular(24),
                          border: Border.all(
                            color: const Color(0xFFFDE047),
                            width: 1.5,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.28),
                              blurRadius: 6,
                              offset: const Offset(0, 2),
                            ),
                          ],
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              width: 28,
                              height: 28,
                              decoration: const BoxDecoration(
                                shape: BoxShape.circle,
                                color: Color(0xFF16A34A),
                              ),
                              child: ClipOval(
                                child: avatarBytes != null
                                    ? Image.memory(
                                        avatarBytes,
                                        width: 28,
                                        height: 28,
                                        fit: BoxFit.cover,
                                        gaplessPlayback: true,
                                      )
                                    : Icon(
                                        user != null
                                            ? Icons.person_rounded
                                            : Icons.login_rounded,
                                        size: 16,
                                        color: Colors.white,
                                      ),
                              ),
                            ),
                            const SizedBox(width: 7),
                            ConstrainedBox(
                              constraints: const BoxConstraints(maxWidth: 118),
                              child: Text(
                                user != null ? user.name : 'Sign In',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w800,
                                  fontSize: 12,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),

                  // Wooden Signboard lifted slightly up so the cute cow's eyes stay clear!
                  PositionedDirectional(
                    top: 96,
                    end: 10,
                    child: Transform.rotate(
                      angle: -0.04,
                      child: Container(
                        width: 162,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 9,
                          vertical: 7,
                        ),
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [
                              Color(0xFFA06332),
                              Color(0xFF70401A),
                            ],
                          ),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: const Color(0xFF4A280E),
                            width: 2,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.30),
                              blurRadius: 8,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        child: Column(
                          children: [
                            Text(
                              _tr('hero_greeting'),
                              textAlign: TextAlign.center,
                              maxLines: 2,
                              style: TextStyle(
                                color: const Color(0xFFFFF59D),
                                fontWeight: FontWeight.w900,
                                fontSize: 12.2,
                                height: 1.15,
                                shadows: [
                                  Shadow(
                                    color: Colors.black.withValues(alpha: 0.7),
                                    offset: const Offset(0, 1.5),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 4),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 7,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: const Color(0xFF3E220D)
                                    .withValues(alpha: 0.6),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Text(
                                _tr('app_subtitle'),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 9.2,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),

                  // Big Glossy 3D Green CTA Pill
                  Positioned(
                    left: 34,
                    right: 34,
                    bottom: 0,
                    child: GestureDetector(
                      onTap: () => widget.onAskAI('general', null),
                      child: Container(
                        height: 50,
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
                              color: Colors.black.withValues(alpha: 0.34),
                              blurRadius: 10,
                              offset: const Offset(0, 5),
                            ),
                          ],
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Icon(
                              Icons.auto_awesome_rounded,
                              color: Color(0xFFFFEE58),
                              size: 23,
                            ),
                            const SizedBox(width: 8),
                            Flexible(
                              child: Text(
                                _tr('hero_cta'),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w900,
                                  fontSize: 16.5,
                                  shadows: [
                                    Shadow(
                                      color:
                                          Colors.black.withValues(alpha: 0.45),
                                      offset: const Offset(0, 1.5),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            const SizedBox(width: 5),
                            const Icon(
                              Icons.chevron_right_rounded,
                              color: Colors.white,
                              size: 25,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),

            // === 4 GLOSSY QUICK-ACTION TILES ===
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 10),
              child: Row(
                children: [
                  Expanded(
                    child: _QuickFeatureTile(
                      imagePath: 'assets/images/icon_schedule.png',
                      fallbackIcon: Icons.calendar_month_rounded,
                      label: 'Care\nSchedule',
                      bgColors: const [Color(0xFFE0F2FE), Color(0xFF93C5FD)],
                      borderColor: const Color(0xFF2563EB),
                      onTap: _showCareScheduleSheet,
                    ),
                  ),
                  const SizedBox(width: 7),
                  Expanded(
                    child: _QuickFeatureTile(
                      imagePath: 'assets/images/icon_health.png',
                      fallbackIcon: Icons.monitor_heart_rounded,
                      label: 'Health\nChecker',
                      bgColors: const [Color(0xFFDCFCE7), Color(0xFF86EFAC)],
                      borderColor: const Color(0xFF16A34A),
                      onTap: () => widget.onAskAI(
                        'general',
                        'Give me a quick livestock health checklist for fever and weakness.',
                      ),
                    ),
                  ),
                  const SizedBox(width: 7),
                  Expanded(
                    child: _QuickFeatureTile(
                      imagePath: 'assets/images/icon_egg.png',
                      fallbackIcon: Icons.egg_rounded,
                      label: _tr('tab_hatch'),
                      bgColors: const [Color(0xFFFEF9C3), Color(0xFFFDE047)],
                      borderColor: const Color(0xFFCA8A04),
                      onTap: widget.onOpenEggTracker,
                    ),
                  ),
                  const SizedBox(width: 7),
                  Expanded(
                    child: _QuickFeatureTile(
                      imagePath: 'assets/images/icon_tips.png',
                      fallbackIcon: Icons.eco_rounded,
                      label: 'Farming\nTips',
                      bgColors: const [Color(0xFFF3E8FF), Color(0xFFD8B4FE)],
                      borderColor: const Color(0xFF7C3AED),
                      onTap: () => widget.onAskAI(
                        'general',
                        'Share 3 short smart tips to keep poultry, goats, and dairy cows healthy.',
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),

            // === WOODEN SECTION BANNER + VIEW ALL PILL ===
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 10),
              child: Row(
                children: [
                  Expanded(
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [Color(0xFFA06332), Color(0xFF6B3E1C)],
                        ),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: const Color(0xFF47270F),
                          width: 2,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.28),
                            blurRadius: 6,
                            offset: const Offset(0, 3),
                          ),
                        ],
                      ),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.eco_rounded,
                            color: Color(0xFF86EFAC),
                            size: 18,
                          ),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              _tr('livestock_section'),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: const Color(0xFFFFF59D),
                                fontWeight: FontWeight.w900,
                                fontSize: 15,
                                shadows: [
                                  Shadow(
                                    color: Colors.black.withValues(alpha: 0.7),
                                    offset: const Offset(0, 1.5),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  GestureDetector(
                    onTap: () =>
                        setState(() => _showAllAnimals = !_showAllAnimals),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [Color(0xFFFFEE58), Color(0xFFF59E0B)],
                        ),
                        borderRadius: BorderRadius.circular(22),
                        border: Border.all(
                          color: const Color(0xFFFEF9C3),
                          width: 2,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.22),
                            blurRadius: 6,
                            offset: const Offset(0, 3),
                          ),
                        ],
                      ),
                      child: Text(
                        _showAllAnimals ? 'Less ←' : 'View All →',
                        style: const TextStyle(
                          fontWeight: FontWeight.w900,
                          fontSize: 12.5,
                          color: Color(0xFF422006),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 10),

            // === GLOSSY 3D HALAL LIVESTOCK CARDS (padding: EdgeInsets.zero fixes giant gap!) ===
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 10),
              child: GridView.builder(
                padding: EdgeInsets.zero,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: visibleAnimals.length,
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2,
                  crossAxisSpacing: 10,
                  mainAxisSpacing: 10,
                  childAspectRatio: 1.62,
                ),
                itemBuilder: (context, index) {
                  final animal = visibleAnimals[index];
                  final subtitle = animal.canHatchEggs
                      ? '${animal.incubationDays} ${_tr('days')}'
                      : animal.normalTempRange;

                  return _GlossyAnimalCard(
                    name: _tr(animal.key),
                    subtitle: subtitle,
                    imagePath: _assetForAnimal(animal.key),
                    emojiFallback: animal.emoji,
                    gradientColors: _cardGradient(animal.key),
                    borderColor: _cardBorderColor(animal.key),
                    buttonColor: _cardButtonColor(animal.key),
                    onTap: () => _showAnimalSheet(animal),
                  );
                },
              ),
            ),
            const SizedBox(height: 12),

            // === HEALTHY ANIMALS HAPPY FARM BOTTOM BANNER ===
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 10),
              child: Container(
                height: 74,
                width: double.infinity,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(
                    color: const Color(0xFFFEF08A),
                    width: 2.2,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.2),
                      blurRadius: 8,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(16),
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      Image.asset(
                        'assets/images/farm_banner.png',
                        fit: BoxFit.cover,
                        gaplessPlayback: true,
                        errorBuilder: (_, __, ___) => Container(
                          decoration: const BoxDecoration(
                            gradient: LinearGradient(
                              colors: [Color(0xFFFEF9C3), Color(0xFF86EFAC)],
                            ),
                          ),
                        ),
                      ),
                      Container(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: AlignmentDirectional.centerStart,
                            end: AlignmentDirectional.centerEnd,
                            colors: [
                              const Color(0xFFFEF9C3).withValues(alpha: 0.90),
                              Colors.transparent,
                            ],
                            stops: const [0.0, 0.72],
                          ),
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 14),
                        child: Row(
                          children: [
                            Container(
                              width: 44,
                              height: 44,
                              decoration: BoxDecoration(
                                gradient: const LinearGradient(
                                  colors: [
                                    Color(0xFF4ADE80),
                                    Color(0xFF15803D),
                                  ],
                                ),
                                shape: BoxShape.circle,
                                border:
                                    Border.all(color: Colors.white, width: 2),
                              ),
                              child: const Icon(
                                Icons.verified_user_rounded,
                                color: Colors.white,
                                size: 25,
                              ),
                            ),
                            const SizedBox(width: 10),
                            const Expanded(
                              child: Text(
                                'Healthy Animals\nHappy Farm',
                                style: TextStyle(
                                  fontSize: 16,
                                  height: 1.12,
                                  fontWeight: FontWeight.w900,
                                  color: Color(0xFF14532D),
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
          ],
        ),
      ),
    );
  }
}

class _QuickFeatureTile extends StatelessWidget {
  final String imagePath;
  final IconData fallbackIcon;
  final String label;
  final List<Color> bgColors;
  final Color borderColor;
  final VoidCallback onTap;

  const _QuickFeatureTile({
    required this.imagePath,
    required this.fallbackIcon,
    required this.label,
    required this.bgColors,
    required this.borderColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 88,
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: bgColors,
          ),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: Colors.white, width: 2.2),
          boxShadow: [
            BoxShadow(
              color: borderColor.withValues(alpha: 0.45),
              offset: const Offset(0, 3.5),
            ),
          ],
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Expanded(
              child: Image.asset(
                imagePath,
                fit: BoxFit.contain,
                gaplessPlayback: true,
                errorBuilder: (_, __, ___) =>
                    Icon(fallbackIcon, color: borderColor, size: 32),
              ),
            ),
            const SizedBox(height: 3),
            Text(
              label,
              textAlign: TextAlign.center,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 10.2,
                height: 1.08,
                fontWeight: FontWeight.w900,
                color: Color(0xFF0F172A),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _GlossyAnimalCard extends StatelessWidget {
  final String name;
  final String subtitle;
  final String imagePath;
  final String emojiFallback;
  final List<Color> gradientColors;
  final Color borderColor;
  final Color buttonColor;
  final VoidCallback onTap;

  const _GlossyAnimalCard({
    required this.name,
    required this.subtitle,
    required this.imagePath,
    required this.emojiFallback,
    required this.gradientColors,
    required this.borderColor,
    required this.buttonColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: gradientColors,
          ),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: Colors.white, width: 2.3),
          boxShadow: [
            BoxShadow(
              color: borderColor.withValues(alpha: 0.45),
              offset: const Offset(0, 4),
              blurRadius: 4,
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(18),
          child: Stack(
            children: [
              // Glossy Top Highlight Strip
              Positioned(
                top: 0,
                left: 0,
                right: 0,
                height: 34,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        Colors.white.withValues(alpha: 0.55),
                        Colors.white.withValues(alpha: 0.0),
                      ],
                    ),
                  ),
                ),
              ),
              // Animal 3D PNG on Start Side (sized cleanly so zero text overlap!)
              PositionedDirectional(
                start: -2,
                bottom: 0,
                top: 2,
                width: 72,
                child: Image.asset(
                  imagePath,
                  fit: BoxFit.contain,
                  gaplessPlayback: true,
                  errorBuilder: (_, __, ___) => Center(
                    child: Text(
                      emojiFallback,
                      style: const TextStyle(fontSize: 40),
                    ),
                  ),
                ),
              ),
              // Name + Full Un-Truncated Temp (FittedBox!)
              PositionedDirectional(
                start: 70,
                end: 6,
                top: 12,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: AlignmentDirectional.centerStart,
                      child: Text(
                        name,
                        maxLines: 1,
                        style: const TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w900,
                          color: Color(0xFF0F172A),
                          height: 1.05,
                        ),
                      ),
                    ),
                    const SizedBox(height: 5),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: AlignmentDirectional.centerStart,
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.thermostat_rounded,
                            size: 15,
                            color: Color(0xFFDC2626),
                          ),
                          const SizedBox(width: 2),
                          Text(
                            subtitle,
                            maxLines: 1,
                            style: const TextStyle(
                              fontSize: 11.2,
                              fontWeight: FontWeight.w900,
                              color: Color(0xFF1E293B),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              // Circular Glossy Arrow Button
              PositionedDirectional(
                end: 7,
                bottom: 7,
                child: Container(
                  width: 28,
                  height: 28,
                  decoration: BoxDecoration(
                    color: buttonColor,
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.white, width: 1.8),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.2),
                        blurRadius: 4,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: const Icon(
                    Icons.chevron_right_rounded,
                    color: Colors.white,
                    size: 18,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MetricPill extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final Color color;

  const _MetricPill({
    required this.icon,
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(11),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          Icon(icon, color: color, size: 20),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: const TextStyle(fontSize: 10.5)),
                Text(
                  value,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w800,
                    color: color,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ScheduleRow extends StatelessWidget {
  final String time;
  final String task;
  final IconData icon;
  final Color color;

  const _ScheduleRow({
    required this.time,
    required this.task,
    required this.icon,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          Icon(icon, color: color, size: 24),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  time,
                  style: TextStyle(
                    fontWeight: FontWeight.w900,
                    fontSize: 12,
                    color: color,
                  ),
                ),
                Text(
                  task,
                  style: const TextStyle(fontSize: 13),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
