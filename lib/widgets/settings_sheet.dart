import 'package:flutter/material.dart';

import '../l10n/app_translations.dart';
import '../models/user_model.dart';
import '../services/auth_service.dart';
import '../services/sound_service.dart';

Future<void> showFarmSettingsSheet({
  required BuildContext context,
  required FarmUser? user,
  required ThemeMode themeMode,
  required String languageCode,
  required ValueChanged<ThemeMode> onThemeChanged,
  required VoidCallback onOpenLanguagePicker,
  required VoidCallback onOpenAuth,
  required VoidCallback onOpenProfile,
  required VoidCallback onAccountDeleted,
}) {
  final isRtl = Directionality.of(context) == TextDirection.rtl;

  return showGeneralDialog<void>(
    context: context,
    barrierDismissible: true,
    barrierLabel: 'Settings',
    barrierColor: Colors.black.withValues(alpha: 0.48),
    transitionDuration: const Duration(milliseconds: 280),
    pageBuilder: (ctx, animation, secondaryAnimation) {
      final width = (MediaQuery.of(ctx).size.width * 0.64).clamp(235.0, 310.0);

      return Align(
        alignment: isRtl ? Alignment.centerLeft : Alignment.centerRight,
        child: Material(
          color: Colors.transparent,
          child: SizedBox(
            width: width,
            height: double.infinity,
            child: _FarmSideSettingsPanel(
              user: user,
              initialThemeMode: themeMode,
              languageCode: languageCode,
              isRtl: isRtl,
              onThemeChanged: onThemeChanged,
              onOpenLanguagePicker: onOpenLanguagePicker,
              onOpenAuth: onOpenAuth,
              onOpenProfile: onOpenProfile,
              onAccountDeleted: onAccountDeleted,
            ),
          ),
        ),
      );
    },
    transitionBuilder: (ctx, animation, secondaryAnimation, child) {
      final begin = Offset(isRtl ? -1.0 : 1.0, 0.0);
      final curved = CurvedAnimation(
        parent: animation,
        curve: Curves.easeOutCubic,
      );
      return SlideTransition(
        position: Tween<Offset>(begin: begin, end: Offset.zero).animate(curved),
        child: child,
      );
    },
  );
}

class _FarmSideSettingsPanel extends StatefulWidget {
  final FarmUser? user;
  final ThemeMode initialThemeMode;
  final String languageCode;
  final bool isRtl;
  final ValueChanged<ThemeMode> onThemeChanged;
  final VoidCallback onOpenLanguagePicker;
  final VoidCallback onOpenAuth;
  final VoidCallback onOpenProfile;
  final VoidCallback onAccountDeleted;

  const _FarmSideSettingsPanel({
    required this.user,
    required this.initialThemeMode,
    required this.languageCode,
    required this.isRtl,
    required this.onThemeChanged,
    required this.onOpenLanguagePicker,
    required this.onOpenAuth,
    required this.onOpenProfile,
    required this.onAccountDeleted,
  });

  @override
  State<_FarmSideSettingsPanel> createState() => _FarmSideSettingsPanelState();
}

class _FarmSideSettingsPanelState extends State<_FarmSideSettingsPanel> {
  late ThemeMode _themeMode;
  bool _deleting = false;

  @override
  void initState() {
    super.initState();
    _themeMode = widget.initialThemeMode;
  }

  void _setTheme(ThemeMode mode) {
    SoundService.play(SoundEffect.tap);
    setState(() => _themeMode = mode);
    widget.onThemeChanged(mode);
  }

  void _showRateDialog() {
    SoundService.play(SoundEffect.tap);
    int stars = 5;
    showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(24),
          ),
          icon: const Icon(
            Icons.star_rounded,
            color: Color(0xFFF59E0B),
            size: 46,
          ),
          title: const Text(
            'Rate FarmAI',
            style: TextStyle(fontWeight: FontWeight.w800),
          ),
          content: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: List.generate(5, (index) {
              final active = index < stars;
              return IconButton(
                onPressed: () {
                  SoundService.play(SoundEffect.tap);
                  setDialogState(() => stars = index + 1);
                },
                icon: Icon(
                  active ? Icons.star_rounded : Icons.star_outline_rounded,
                  color: const Color(0xFFF59E0B),
                  size: 32,
                ),
              );
            }),
          ),
          actionsAlignment: MainAxisAlignment.center,
          actions: [
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: const Color(0xFF16A34A),
              ),
              onPressed: () {
                SoundService.play(SoundEffect.success);
                Navigator.pop(ctx);
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text('JazakAllah! You rated FarmAI $stars/5 ⭐'),
                    backgroundColor: const Color(0xFF15803D),
                  ),
                );
              },
              child: const Text('Submit'),
            ),
          ],
        ),
      ),
    );
  }

  void _showPrivacyDialog() {
    SoundService.play(SoundEffect.tap);
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        icon: const Icon(
          Icons.privacy_tip_rounded,
          color: Color(0xFF0284C7),
          size: 40,
        ),
        title: const Text(
          'Privacy Policy',
          style: TextStyle(fontWeight: FontWeight.w800),
        ),
        content: const SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'FarmAI (AJM App Labs) protects your privacy. Account info, profile photo, animal checkup photos, and voice queries are processed securely over HTTPS via Back4App Cloud Code with zero exposed API keys. No data is sold and no third-party ads are shown.',
                style: TextStyle(height: 1.45, fontSize: 13),
              ),
              SizedBox(height: 10),
              Text(
                'AI Disclaimer: Tips are for informational care only and do not replace a licensed veterinarian.',
                style: TextStyle(
                  height: 1.4,
                  fontSize: 12.2,
                  fontWeight: FontWeight.w700,
                ),
              ),
              SizedBox(height: 12),
              Text(
                'Privacy URL:',
                style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800),
              ),
              SelectableText(
                'https://ajmapps.github.io/farmai-app/',
                style: TextStyle(
                  fontSize: 12,
                  color: Color(0xFF0284C7),
                  fontWeight: FontWeight.w700,
                ),
              ),
              SizedBox(height: 8),
              Text(
                'Account Deletion URL:',
                style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800),
              ),
              SelectableText(
                'https://ajmapps.github.io/farmai-app/delete-account.html',
                style: TextStyle(
                  fontSize: 12,
                  color: Color(0xFFDC2626),
                  fontWeight: FontWeight.w700,
                ),
              ),
              SizedBox(height: 8),
              Text(
                'Support Email:',
                style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800),
              ),
              SelectableText(
                'oaehoi398@gmail.com',
                style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
              ),
            ],
          ),
        ),
        actions: [
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: const Color(0xFF15803D),
            ),
            onPressed: () => Navigator.pop(ctx),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }

  void _showAboutDialog() {
    SoundService.play(SoundEffect.tap);
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(18),
              child: Image.asset(
                'assets/images/app_icon.png',
                width: 68,
                height: 68,
                fit: BoxFit.cover,
                gaplessPlayback: true,
                errorBuilder: (_, __, ___) =>
                    const Text('🐓', style: TextStyle(fontSize: 44)),
              ),
            ),
            const SizedBox(height: 12),
            const Text(
              'FarmAI v2.2',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.w900),
            ),
            const Text(
              'Powered By AJM App Labs',
              style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 10),
            const Text(
              '100% Halal Livestock & Smart AI Vet Assistant supporting 15 languages with full RTL, 21-day egg hatching tracker, photo checkup, and live voice call.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 13, height: 1.4),
            ),
            const SizedBox(height: 10),
            const SelectableText(
              'oaehoi398@gmail.com',
              style: TextStyle(
                fontSize: 12,
                color: Color(0xFF15803D),
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
        actionsAlignment: MainAxisAlignment.center,
        actions: [
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: const Color(0xFF15803D),
            ),
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  Future<void> _confirmDeleteAccount() async {
    final user = widget.user;
    if (user == null) return;
    SoundService.play(SoundEffect.warning);

    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        icon: const Icon(
          Icons.delete_forever_rounded,
          color: Color(0xFFDC2626),
          size: 46,
        ),
        title: const Text(
          'Say Goodbye to Your Farm?',
          style: TextStyle(fontWeight: FontWeight.w900),
        ),
        content: const Text(
          'This will permanently erase your profile, saved egg hatching batches, and AI chat history. Ready to delete forever?',
          textAlign: TextAlign.center,
          style: TextStyle(height: 1.45),
        ),
        actionsAlignment: MainAxisAlignment.center,
        actions: [
          OutlinedButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: const Color(0xFFDC2626),
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirm != true || !mounted) return;
    setState(() => _deleting = true);
    try {
      await AuthService.deleteAccount(user);
      if (!mounted) return;
      Navigator.pop(context);
      widget.onAccountDeleted();
    } catch (e) {
      SoundService.play(SoundEffect.error);
      if (!mounted) return;
      setState(() => _deleting = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.toString())),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final lang = AppTranslations.getLanguage(widget.languageCode);
    final user = widget.user;
    final avatarBytes = user?.profileImageBytes;

    final borderRadius = widget.isRtl
        ? const BorderRadius.horizontal(right: Radius.circular(30))
        : const BorderRadius.horizontal(left: Radius.circular(30));

    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: isDark
              ? const [Color(0xFF0E2317), Color(0xFF102A1B)]
              : const [Color(0xFFF3FBF4), Color(0xFFE6F7EA)],
        ),
        borderRadius: borderRadius,
        border: Border(
          left: widget.isRtl
              ? BorderSide.none
              : const BorderSide(color: Color(0xFF4ADE80), width: 2.5),
          right: widget.isRtl
              ? const BorderSide(color: Color(0xFF4ADE80), width: 2.5)
              : BorderSide.none,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.30),
            blurRadius: 24,
            offset: Offset(widget.isRtl ? 6 : -6, 0),
          ),
        ],
      ),
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  const Icon(
                    Icons.tune_rounded,
                    color: Color(0xFF15803D),
                    size: 24,
                  ),
                  const Spacer(),
                  IconButton.filledTonal(
                    onPressed: () {
                      SoundService.play(SoundEffect.tap);
                      Navigator.pop(context);
                    },
                    icon: const Icon(Icons.close_rounded, size: 20),
                    style: IconButton.styleFrom(
                      backgroundColor: isDark
                          ? const Color(0xFF1E3A2A)
                          : const Color(0xFFD1FAE5),
                      foregroundColor:
                          isDark ? Colors.white : const Color(0xFF14532D),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              InkWell(
                borderRadius: BorderRadius.circular(22),
                onTap: () {
                  Navigator.pop(context);
                  if (user != null) {
                    widget.onOpenProfile();
                  } else {
                    widget.onOpenAuth();
                  }
                },
                child: Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: isDark
                          ? const [Color(0xFF1D3B2A), Color(0xFF162C20)]
                          : const [Color(0xFFFFFFFF), Color(0xFFDCFCE7)],
                    ),
                    borderRadius: BorderRadius.circular(22),
                    border: Border.all(
                      color: const Color(0xFF22C55E).withValues(alpha: 0.45),
                      width: 1.6,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.06),
                        blurRadius: 10,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Column(
                    children: [
                      Container(
                        width: 72,
                        height: 72,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: const Color(0xFF16A34A),
                            width: 3,
                          ),
                          color: const Color(0xFF15803D),
                        ),
                        child: ClipOval(
                          child: avatarBytes != null
                              ? Image.memory(
                                  avatarBytes,
                                  width: 66,
                                  height: 66,
                                  fit: BoxFit.cover,
                                  gaplessPlayback: true,
                                )
                              : Icon(
                                  user != null
                                      ? Icons.person_rounded
                                      : Icons.login_rounded,
                                  color: Colors.white,
                                  size: 34,
                                ),
                        ),
                      ),
                      const SizedBox(height: 10),
                      Text(
                        user != null ? user.name : 'Guest Farmer',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        user != null
                            ? '${user.countryFlag} ${user.country}'
                            : 'Tap to Sign In',
                        style: TextStyle(
                          fontSize: 12,
                          color: isDark
                              ? Colors.grey.shade300
                              : Colors.grey.shade700,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color:
                              const Color(0xFF16A34A).withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Icon(
                          user != null
                              ? Icons.edit_rounded
                              : Icons.arrow_forward_rounded,
                          size: 16,
                          color: const Color(0xFF15803D),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(5),
                decoration: BoxDecoration(
                  color: isDark ? const Color(0xFF172D20) : Colors.white,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(
                    color: Colors.grey.withValues(alpha: 0.2),
                  ),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: _ThemePill(
                        icon: Icons.brightness_auto_rounded,
                        selected: _themeMode == ThemeMode.system,
                        onTap: () => _setTheme(ThemeMode.system),
                      ),
                    ),
                    const SizedBox(width: 5),
                    Expanded(
                      child: _ThemePill(
                        icon: Icons.light_mode_rounded,
                        selected: _themeMode == ThemeMode.light,
                        onTap: () => _setTheme(ThemeMode.light),
                      ),
                    ),
                    const SizedBox(width: 5),
                    Expanded(
                      child: _ThemePill(
                        icon: Icons.dark_mode_rounded,
                        selected: _themeMode == ThemeMode.dark,
                        onTap: () => _setTheme(ThemeMode.dark),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 10),
              GestureDetector(
                onTap: () async {
                  await SoundService.toggle();
                  if (mounted) setState(() {});
                },
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    color: isDark ? const Color(0xFF172D20) : Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: SoundService.isEnabled
                          ? const Color(0xFF22C55E).withValues(alpha: 0.45)
                          : Colors.grey.withValues(alpha: 0.25),
                    ),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        SoundService.isEnabled
                            ? Icons.volume_up_rounded
                            : Icons.volume_off_rounded,
                        color: SoundService.isEnabled
                            ? const Color(0xFF16A34A)
                            : Colors.grey.shade500,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        SoundService.isEnabled ? 'SFX On' : 'SFX Off',
                        style: const TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Expanded(
                child: GridView.count(
                  padding: EdgeInsets.zero,
                  crossAxisCount: 2,
                  crossAxisSpacing: 12,
                  mainAxisSpacing: 12,
                  childAspectRatio: 1.12,
                  children: [
                    _IconActionTile(
                      icon: Icons.language_rounded,
                      badgeText: lang.flag,
                      color: const Color(0xFF0284C7),
                      onTap: () {
                        Navigator.pop(context);
                        widget.onOpenLanguagePicker();
                      },
                    ),
                    _IconActionTile(
                      icon: Icons.star_rounded,
                      color: const Color(0xFFF59E0B),
                      onTap: _showRateDialog,
                    ),
                    _IconActionTile(
                      icon: Icons.privacy_tip_rounded,
                      color: const Color(0xFF0F766E),
                      onTap: _showPrivacyDialog,
                    ),
                    _IconActionTile(
                      icon: Icons.description_rounded,
                      color: const Color(0xFF7C3AED),
                      onTap: () {
                        SoundService.play(SoundEffect.tap);
                        showLicensePage(
                          context: context,
                          applicationName: 'FarmAI',
                          applicationVersion: '2.2.0',
                          applicationLegalese: '© AJM App Labs',
                        );
                      },
                    ),
                    _IconActionTile(
                      icon: Icons.info_rounded,
                      color: const Color(0xFF16A34A),
                      onTap: _showAboutDialog,
                    ),
                    if (user != null)
                      _IconActionTile(
                        icon: _deleting
                            ? Icons.hourglass_top_rounded
                            : Icons.delete_forever_rounded,
                        color: const Color(0xFFDC2626),
                        onTap: _deleting ? () {} : _confirmDeleteAccount,
                      )
                    else
                      _IconActionTile(
                        icon: Icons.person_add_alt_1_rounded,
                        color: const Color(0xFF15803D),
                        onTap: () {
                          Navigator.pop(context);
                          widget.onOpenAuth();
                        },
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 6),
              Center(
                child: Text(
                  'AJM App Labs',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.4,
                    color: isDark
                        ? Colors.green.shade300.withValues(alpha: 0.7)
                        : const Color(0xFF166534).withValues(alpha: 0.7),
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

class _ThemePill extends StatelessWidget {
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  const _ThemePill({
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(
          gradient: selected
              ? const LinearGradient(
                  colors: [Color(0xFF22C55E), Color(0xFF15803D)],
                )
              : null,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Icon(
          icon,
          size: 22,
          color: selected ? Colors.white : Colors.grey.shade500,
        ),
      ),
    );
  }
}

class _IconActionTile extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String? badgeText;
  final VoidCallback onTap;

  const _IconActionTile({
    required this.icon,
    required this.color,
    this.badgeText,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Material(
      color: isDark
          ? color.withValues(alpha: 0.18)
          : color.withValues(alpha: 0.11),
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: color.withValues(alpha: 0.38),
              width: 1.6,
            ),
          ),
          child: Stack(
            alignment: Alignment.center,
            children: [
              Icon(icon, color: color, size: 32),
              if (badgeText != null)
                Positioned(
                  top: 7,
                  right: 9,
                  child: Text(
                    badgeText!,
                    style: const TextStyle(fontSize: 15),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
