import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'l10n/app_translations.dart';
import 'models/user_model.dart';
import 'screens/ai_chat_screen.dart';
import 'screens/auth_screen.dart';
import 'screens/egg_tracker_screen.dart';
import 'screens/home_screen.dart';
import 'screens/onboarding_screen.dart';
import 'screens/profile_screen.dart';
import 'screens/splash_screen.dart';
import 'screens/voice_call_screen.dart';
import 'services/auth_service.dart';
import 'services/sound_service.dart';
import 'widgets/settings_sheet.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SoundService.init();
  runApp(const FarmAIApp());
}

enum _AppStage { splash, onboarding, main }

class FarmAIApp extends StatefulWidget {
  const FarmAIApp({super.key});

  @override
  State<FarmAIApp> createState() => _FarmAIAppState();
}

class _FarmAIAppState extends State<FarmAIApp> {
  static const String _langKey = 'farmai_language_code_v1';
  static const String _themeKey = 'farmai_theme_mode_v2';
  static const String _onboardKey = 'farmai_onboarding_done_v2';

  _AppStage _stage = _AppStage.splash;
  String _languageCode = 'en';
  ThemeMode _themeMode = ThemeMode.system;
  bool _onboardingDone = false;
  FarmUser? _user;

  @override
  void initState() {
    super.initState();
    _bootstrap();
  }

  Future<void> _bootstrap() async {
    final prefs = await SharedPreferences.getInstance();
    final savedLang = prefs.getString(_langKey);
    final savedTheme = prefs.getString(_themeKey);
    final onboardDone = prefs.getBool(_onboardKey) ?? false;
    final savedUser = await AuthService.loadSavedUser();

    if (!mounted) return;
    setState(() {
      if (savedLang != null && savedLang.isNotEmpty) {
        _languageCode = savedLang;
      }
      _themeMode = _parseTheme(savedTheme);
      _onboardingDone = onboardDone;
      _user = savedUser;
    });
  }

  ThemeMode _parseTheme(String? value) {
    switch (value) {
      case 'light':
        return ThemeMode.light;
      case 'dark':
        return ThemeMode.dark;
      default:
        return ThemeMode.system;
    }
  }

  Future<void> _changeLanguage(String code) async {
    SoundService.play(SoundEffect.tap);
    setState(() => _languageCode = code);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_langKey, code);
  }

  Future<void> _changeTheme(ThemeMode mode) async {
    setState(() => _themeMode = mode);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_themeKey, mode.name);
  }

  void _onSplashDone() {
    setState(() {
      _stage = _onboardingDone ? _AppStage.main : _AppStage.onboarding;
    });
  }

  void _onOnboardingDone() {
    SoundService.play(SoundEffect.success);
    setState(() {
      _onboardingDone = true;
      _stage = _AppStage.main;
    });
  }

  @override
  Widget build(BuildContext context) {
    final currentLang = AppTranslations.getLanguage(_languageCode);
    final supportedLocales =
        kSupportedLanguages.map((l) => l.materialLocale).toSet().toList();

    return MaterialApp(
      title: 'FarmAI',
      debugShowCheckedModeBanner: false,
      themeMode: _themeMode,
      locale: currentLang.materialLocale,
      supportedLocales: supportedLocales,
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      theme: ThemeData(
        useMaterial3: true,
        brightness: Brightness.light,
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF15803D),
          brightness: Brightness.light,
          surface: const Color(0xFFF3FBF4),
        ),
        scaffoldBackgroundColor: const Color(0xFFF3FBF4),
      ),
      darkTheme: ThemeData(
        useMaterial3: true,
        brightness: Brightness.dark,
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF22C55E),
          brightness: Brightness.dark,
          surface: const Color(0xFF0E1D14),
        ),
        scaffoldBackgroundColor: const Color(0xFF0E1D14),
      ),
      builder: (context, child) {
        return Directionality(
          textDirection: currentLang.textDirection,
          child: child ?? const SizedBox.shrink(),
        );
      },
      home: _buildStage(),
    );
  }

  Widget _buildStage() {
    switch (_stage) {
      case _AppStage.splash:
        return SplashScreen(onFinished: _onSplashDone);
      case _AppStage.onboarding:
        return OnboardingScreen(onComplete: _onOnboardingDone);
      case _AppStage.main:
        return MainShell(
          languageCode: _languageCode,
          themeMode: _themeMode,
          user: _user,
          onLanguageChanged: _changeLanguage,
          onThemeChanged: _changeTheme,
          onUserChanged: (u) => setState(() => _user = u),
        );
    }
  }
}

class MainShell extends StatefulWidget {
  final String languageCode;
  final ThemeMode themeMode;
  final FarmUser? user;
  final Future<void> Function(String code) onLanguageChanged;
  final Future<void> Function(ThemeMode mode) onThemeChanged;
  final ValueChanged<FarmUser?> onUserChanged;

  const MainShell({
    super.key,
    required this.languageCode,
    required this.themeMode,
    required this.user,
    required this.onLanguageChanged,
    required this.onThemeChanged,
    required this.onUserChanged,
  });

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell>
    with SingleTickerProviderStateMixin {
  int _currentTab = 0;
  String _pendingAnimalKey = 'general';
  String? _pendingPrompt;
  int _triggerTicket = 0;
  late final AnimationController _callPulseCtrl;

  String _tr(String key) => AppTranslations.t(widget.languageCode, key);

  @override
  void initState() {
    super.initState();
    _callPulseCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1600),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _callPulseCtrl.dispose();
    super.dispose();
  }

  void _openVoiceCall() {
    SoundService.play(SoundEffect.tap);
    Navigator.push<void>(
      context,
      MaterialPageRoute(
        builder: (_) => VoiceCallScreen(
          languageCode: widget.languageCode,
          user: widget.user,
        ),
      ),
    );
  }

  Future<void> _openAuth({bool signUpFirst = false, String? reason}) async {
    SoundService.play(reason != null ? SoundEffect.warning : SoundEffect.tap);
    final result = await Navigator.push<FarmUser>(
      context,
      MaterialPageRoute(
        builder: (_) => AuthScreen(
          initialSignUp: signUpFirst,
          reasonMessage: reason,
        ),
      ),
    );
    if (result != null && mounted) {
      SoundService.play(SoundEffect.success);
      widget.onUserChanged(result);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Welcome to FarmAI, ${result.name}! 🐓'),
          backgroundColor: const Color(0xFF15803D),
        ),
      );
    }
  }

  void _openProfile() {
    SoundService.play(SoundEffect.tap);
    final user = widget.user;
    if (user == null) {
      _openAuth();
      return;
    }
    Navigator.push<void>(
      context,
      MaterialPageRoute(
        builder: (_) => ProfileScreen(
          user: user,
          onUserUpdated: (updated) {
            SoundService.play(SoundEffect.success);
            widget.onUserChanged(updated);
          },
          onSignedOut: () {
            SoundService.play(SoundEffect.tap);
            widget.onUserChanged(null);
          },
        ),
      ),
    );
  }

  void _openSettings() {
    SoundService.play(SoundEffect.tap);
    showFarmSettingsSheet(
      context: context,
      user: widget.user,
      themeMode: widget.themeMode,
      languageCode: widget.languageCode,
      onThemeChanged: (mode) => widget.onThemeChanged(mode),
      onOpenLanguagePicker: _showLanguagePicker,
      onOpenAuth: () => _openAuth(signUpFirst: false),
      onOpenProfile: _openProfile,
      onAccountDeleted: () {
        SoundService.play(SoundEffect.delete);
        widget.onUserChanged(null);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Your FarmAI account has been permanently deleted.'),
          ),
        );
      },
    );
  }

  void _openAskAI(String animalKey, String? starterPrompt) {
    SoundService.play(SoundEffect.tabSwitch);
    setState(() {
      _pendingAnimalKey = animalKey;
      _pendingPrompt = starterPrompt;
      _triggerTicket++;
      _currentTab = 2;
    });
  }

  void _showLanguagePicker() {
    SoundService.play(SoundEffect.tap);
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        final isDark = Theme.of(ctx).brightness == Brightness.dark;
        return Container(
          height: MediaQuery.of(ctx).size.height * 0.72,
          decoration: BoxDecoration(
            color: isDark ? const Color(0xFF132219) : Colors.white,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
          ),
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
          child: Column(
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
              Text(
                _tr('choose_language'),
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 10),
              Expanded(
                child: ListView.builder(
                  itemCount: kSupportedLanguages.length,
                  itemBuilder: (context, index) {
                    final lang = kSupportedLanguages[index];
                    final selected = lang.code == widget.languageCode;
                    return ListTile(
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                      selected: selected,
                      selectedTileColor:
                          const Color(0xFF15803D).withValues(alpha: 0.10),
                      leading: Text(
                        lang.flag,
                        style: const TextStyle(fontSize: 22),
                      ),
                      title: Text(
                        lang.nativeName,
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                      subtitle: Text(
                        '${lang.name}${lang.isRtl ? ' • RTL' : ''}',
                        style: const TextStyle(fontSize: 12),
                      ),
                      trailing: selected
                          ? const Icon(
                              Icons.check_circle_rounded,
                              color: Color(0xFF15803D),
                            )
                          : null,
                      onTap: () {
                        Navigator.pop(ctx);
                        widget.onLanguageChanged(lang.code);
                      },
                    );
                  },
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  PreferredSizeWidget? _buildTabAppBar() {
    if (_currentTab == 0) return null;
    final lang = AppTranslations.getLanguage(widget.languageCode);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return AppBar(
      backgroundColor: isDark ? const Color(0xFF102418) : const Color(0xFF15803D),
      foregroundColor: Colors.white,
      title: Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(9),
            child: Image.asset(
              'assets/images/app_icon.png',
              width: 30,
              height: 30,
              fit: BoxFit.cover,
              gaplessPlayback: true,
              errorBuilder: (_, __, ___) => const Text('🐓'),
            ),
          ),
          const SizedBox(width: 10),
          Text(
            _currentTab == 1 ? _tr('tab_hatch') : _tr('tab_ai'),
            style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 18),
          ),
        ],
      ),
      actions: [
        if (_currentTab == 2)
          IconButton(
            onPressed: _openVoiceCall,
            icon: const Icon(Icons.call_rounded, color: Color(0xFFFEF08A)),
            tooltip: 'Voice Call AI Vet',
          ),
        GestureDetector(
          onTap: _showLanguagePicker,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.2),
              borderRadius: BorderRadius.circular(18),
            ),
            child: Row(
              children: [
                Text(lang.flag, style: const TextStyle(fontSize: 14)),
                const SizedBox(width: 4),
                Text(
                  lang.code.split('_').first.toUpperCase(),
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 11.5,
                  ),
                ),
              ],
            ),
          ),
        ),
        IconButton(
          onPressed: _openSettings,
          icon: const Icon(Icons.settings_rounded),
        ),
      ],
    );
  }

  Widget _buildFloatingCallAvatar() {
    return AnimatedBuilder(
      animation: _callPulseCtrl,
      builder: (context, _) {
        final t = Curves.easeInOut.transform(_callPulseCtrl.value);
        return GestureDetector(
          onTap: _openVoiceCall,
          child: Container(
            padding: const EdgeInsets.all(3),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: const LinearGradient(
                colors: [Color(0xFF38BDF8), Color(0xFF4ADE80), Color(0xFFFDE047)],
              ),
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFF38BDF8)
                      .withValues(alpha: 0.35 + t * 0.35),
                  blurRadius: 14 + t * 10,
                  spreadRadius: 1 + t * 2,
                ),
              ],
            ),
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                Container(
                  width: 58,
                  height: 58,
                  decoration: const BoxDecoration(
                    shape: BoxShape.circle,
                    color: Color(0xFF0A3D22),
                  ),
                  child: ClipOval(
                    child: Image.asset(
                      'assets/images/ai_head.png',
                      fit: BoxFit.cover,
                      gaplessPlayback: true,
                      errorBuilder: (_, __, ___) => const Icon(
                        Icons.call_rounded,
                        color: Colors.white,
                        size: 28,
                      ),
                    ),
                  ),
                ),
                Positioned(
                  bottom: -2,
                  right: -2,
                  child: Container(
                    padding: const EdgeInsets.all(5),
                    decoration: BoxDecoration(
                      color: const Color(0xFF16A34A),
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.white, width: 1.8),
                    ),
                    child: const Icon(
                      Icons.call_rounded,
                      color: Colors.white,
                      size: 13,
                    ),
                  ),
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
    return Scaffold(
      appBar: _buildTabAppBar(),
      floatingActionButton: _currentTab == 0 ? _buildFloatingCallAvatar() : null,
      body: IndexedStack(
        index: _currentTab,
        children: [
          HomeScreen(
            languageCode: widget.languageCode,
            user: widget.user,
            onOpenSettings: _openSettings,
            onOpenLanguagePicker: _showLanguagePicker,
            onOpenAuth: () => _openAuth(signUpFirst: false),
            onOpenProfile: _openProfile,
            onAskAI: _openAskAI,
            onOpenEggTracker: () {
              SoundService.play(SoundEffect.tabSwitch);
              setState(() => _currentTab = 1);
            },
          ),
          EggTrackerScreen(
            languageCode: widget.languageCode,
            user: widget.user,
            onRequireAuth: () => _openAuth(
              signUpFirst: true,
              reason:
                  'Sign up to save your 21-day egg hatching batches & progress.',
            ),
            onAskAI: _openAskAI,
          ),
          AIChatScreen(
            languageCode: widget.languageCode,
            user: widget.user,
            onRequireAuth: () => _openAuth(
              signUpFirst: true,
              reason:
                  'Sign up to chat with FarmAI Vet and keep your history saved.',
            ),
            pendingAnimalKey: _pendingAnimalKey,
            pendingPrompt: _pendingPrompt,
            triggerTicket: _triggerTicket,
          ),
        ],
      ),
      bottomNavigationBar: _FarmGlossyBottomBar(
        currentIndex: _currentTab,
        labels: [
          _tr('tab_home'),
          _tr('tab_hatch'),
          _tr('tab_ai'),
        ],
        onTap: (index) {
          if (index != _currentTab) {
            SoundService.play(SoundEffect.tabSwitch);
            setState(() => _currentTab = index);
          } else {
            SoundService.play(SoundEffect.tap);
          }
        },
      ),
    );
  }
}

class _FarmGlossyBottomBar extends StatelessWidget {
  final int currentIndex;
  final List<String> labels;
  final ValueChanged<int> onTap;

  const _FarmGlossyBottomBar({
    required this.currentIndex,
    required this.labels,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    const icons = [
      Icons.home_rounded,
      Icons.water_drop_rounded,
      Icons.medical_services_rounded,
    ];

    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF0E683B), Color(0xFF084225)],
        ),
        border: Border(
          top: BorderSide(color: Color(0xFF7BE84A), width: 2),
        ),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(10, 6, 10, 6),
          child: Row(
            children: List.generate(3, (index) {
              final selected = index == currentIndex;
              return Expanded(
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => onTap(index),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 220),
                    padding: const EdgeInsets.symmetric(vertical: 7),
                    decoration: BoxDecoration(
                      gradient: selected
                          ? const LinearGradient(
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                              colors: [
                                Color(0xFF4ADE38),
                                Color(0xFF15803D),
                              ],
                            )
                          : null,
                      borderRadius: BorderRadius.circular(24),
                      border: selected
                          ? Border.all(
                              color: const Color(0xFFD9FF8C),
                              width: 1.8,
                            )
                          : null,
                      boxShadow: selected
                          ? [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: 0.28),
                                blurRadius: 8,
                                offset: const Offset(0, 3),
                              ),
                            ]
                          : null,
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(icons[index], color: Colors.white, size: 24),
                        const SizedBox(height: 2),
                        Text(
                          labels[index],
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 11.5,
                            fontWeight:
                                selected ? FontWeight.w900 : FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            }),
          ),
        ),
      ),
    );
  }
}
