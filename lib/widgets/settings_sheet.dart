import 'package:flutter/material.dart';

import '../l10n/app_translations.dart';
import '../models/user_model.dart';
import '../services/auth_service.dart';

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
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (ctx) => _FarmSettingsSheet(
      user: user,
      initialThemeMode: themeMode,
      languageCode: languageCode,
      onThemeChanged: onThemeChanged,
      onOpenLanguagePicker: onOpenLanguagePicker,
      onOpenAuth: onOpenAuth,
      onOpenProfile: onOpenProfile,
      onAccountDeleted: onAccountDeleted,
    ),
  );
}

class _FarmSettingsSheet extends StatefulWidget {
  final FarmUser? user;
  final ThemeMode initialThemeMode;
  final String languageCode;
  final ValueChanged<ThemeMode> onThemeChanged;
  final VoidCallback onOpenLanguagePicker;
  final VoidCallback onOpenAuth;
  final VoidCallback onOpenProfile;
  final VoidCallback onAccountDeleted;

  const _FarmSettingsSheet({
    required this.user,
    required this.initialThemeMode,
    required this.languageCode,
    required this.onThemeChanged,
    required this.onOpenLanguagePicker,
    required this.onOpenAuth,
    required this.onOpenProfile,
    required this.onAccountDeleted,
  });

  @override
  State<_FarmSettingsSheet> createState() => _FarmSettingsSheetState();
}

class _FarmSettingsSheetState extends State<_FarmSettingsSheet> {
  late ThemeMode _themeMode;
  bool _deleting = false;

  @override
  void initState() {
    super.initState();
    _themeMode = widget.initialThemeMode;
  }

  void _setTheme(ThemeMode mode) {
    setState(() => _themeMode = mode);
    widget.onThemeChanged(mode);
  }

  void _showRateDialog() {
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
                onPressed: () => setDialogState(() => stars = index + 1),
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
        content: const Text(
          'FarmAI (Ajm Apps) respects your privacy. Your account details and profile picture are securely stored on Back4App Cloud solely to save your farm progress and AI history. Your AI questions are processed securely via Back4App Cloud Code with zero exposed API keys. You can permanently delete your account anytime from Settings.',
          style: TextStyle(height: 1.45, fontSize: 13.5),
        ),
        actions: [
          FilledButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }

  void _showAboutDialog() {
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
                errorBuilder: (_, __, ___) =>
                    const Text('🐓', style: TextStyle(fontSize: 44)),
              ),
            ),
            const SizedBox(height: 12),
            const Text(
              'FarmAI v2.0',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.w900),
            ),
            const Text(
              'by Ajm Apps • Tech With Waqar',
              style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 10),
            const Text(
              '100% Halal Livestock & Smart AI Vet Assistant supporting 15 languages with full RTL, 21-day egg hatching tracker, and Back4App Cloud Sync.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 13, height: 1.4),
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
          'This will permanently erase your profile, egg hatching progress, and AI chat history. Ready to delete forever?',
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

    return Container(
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF132219) : const Color(0xFFF6FBF7),
        borderRadius: const BorderRadius.vertical(top: Radius.circular(30)),
        border: Border(
          top: BorderSide(
            color: const Color(0xFF22C55E).withValues(alpha: 0.45),
            width: 2.5,
          ),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.25),
            blurRadius: 24,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      padding: const EdgeInsets.fromLTRB(18, 10, 18, 22),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Drag Handle
            Container(
              width: 44,
              height: 5,
              decoration: BoxDecoration(
                color: Colors.grey.shade400.withValues(alpha: 0.6),
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            const SizedBox(height: 14),

            // User Profile Header Row
            InkWell(
              borderRadius: BorderRadius.circular(20),
              onTap: () {
                Navigator.pop(context);
                if (user != null) {
                  widget.onOpenProfile();
                } else {
                  widget.onOpenAuth();
                }
              },
              child: Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: isDark
                        ? const [Color(0xFF1C3526), Color(0xFF15291E)]
                        : const [Color(0xFFDCFCE7), Color(0xFFE0F2FE)],
                  ),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: const Color(0xFF22C55E).withValues(alpha: 0.35),
                  ),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 50,
                      height: 50,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: const Color(0xFF16A34A),
                          width: 2.5,
                        ),
                        color: const Color(0xFF15803D),
                        image: avatarBytes != null
                            ? DecorationImage(
                                image: MemoryImage(avatarBytes),
                                fit: BoxFit.cover,
                              )
                            : null,
                      ),
                      child: avatarBytes == null
                          ? Icon(
                              user != null
                                  ? Icons.person_rounded
                                  : Icons.login_rounded,
                              color: Colors.white,
                              size: 26,
                            )
                          : null,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            user != null ? user.name : 'Guest Farmer',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          Text(
                            user != null
                                ? '${user.countryFlag} ${user.country}'
                                : 'Tap to Sign In / Sign Up',
                            style: TextStyle(
                              fontSize: 12,
                              color: isDark
                                  ? Colors.grey.shade300
                                  : Colors.grey.shade700,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Icon(
                      user != null
                          ? Icons.edit_rounded
                          : Icons.arrow_forward_ios_rounded,
                      size: 18,
                      color: const Color(0xFF15803D),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 14),

            // Icon-Only Theme Mode Switcher (Default / Light / Dark)
            Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: isDark ? const Color(0xFF1A2D22) : Colors.white,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(
                  color: Colors.grey.withValues(alpha: 0.18),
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
                  const SizedBox(width: 6),
                  Expanded(
                    child: _ThemePill(
                      icon: Icons.light_mode_rounded,
                      selected: _themeMode == ThemeMode.light,
                      onTap: () => _setTheme(ThemeMode.light),
                    ),
                  ),
                  const SizedBox(width: 6),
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
            const SizedBox(height: 14),

            // Stylish Smart Icon Action Grid
            GridView.count(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              crossAxisCount: 3,
              crossAxisSpacing: 10,
              mainAxisSpacing: 10,
              childAspectRatio: 1.18,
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
                    showLicensePage(
                      context: context,
                      applicationName: 'FarmAI',
                      applicationVersion: '2.0.0',
                      applicationLegalese: '© Ajm Apps • Tech With Waqar',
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
          ],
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
        padding: const EdgeInsets.symmetric(vertical: 11),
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
          ? color.withValues(alpha: 0.16)
          : color.withValues(alpha: 0.10),
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: color.withValues(alpha: 0.35),
              width: 1.4,
            ),
          ),
          child: Stack(
            alignment: Alignment.center,
            children: [
              Icon(icon, color: color, size: 30),
              if (badgeText != null)
                Positioned(
                  top: 6,
                  right: 8,
                  child: Text(
                    badgeText!,
                    style: const TextStyle(fontSize: 13),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
