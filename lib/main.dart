import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'l10n/app_translations.dart';
import 'screens/ai_chat_screen.dart';
import 'screens/egg_tracker_screen.dart';
import 'screens/home_screen.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const FarmAIApp());
}

class FarmAIApp extends StatefulWidget {
  const FarmAIApp({super.key});

  @override
  State<FarmAIApp> createState() => _FarmAIAppState();
}

class _FarmAIAppState extends State<FarmAIApp> {
  static const String _langKey = 'farmai_language_code_v1';
  String _languageCode = 'en';

  @override
  void initState() {
    super.initState();
    _loadLanguage();
  }

  Future<void> _loadLanguage() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getString(_langKey);
    if (saved != null && saved.isNotEmpty && mounted) {
      setState(() => _languageCode = saved);
    }
  }

  Future<void> _changeLanguage(String code) async {
    setState(() => _languageCode = code);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_langKey, code);
  }

  @override
  Widget build(BuildContext context) {
    final currentLang = AppTranslations.getLanguage(_languageCode);
    final supportedLocales =
        kSupportedLanguages.map((l) => l.materialLocale).toSet().toList();

    return MaterialApp(
      title: 'FarmAI',
      debugShowCheckedModeBanner: false,
      locale: currentLang.materialLocale,
      supportedLocales: supportedLocales,
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF0F766E),
          surface: const Color(0xFFF4F7F5),
        ),
        scaffoldBackgroundColor: const Color(0xFFF4F7F5),
        appBarTheme: const AppBarTheme(
          backgroundColor: Colors.white,
          foregroundColor: Color(0xFF0F172A),
          surfaceTintColor: Colors.transparent,
          elevation: 0,
          centerTitle: false,
        ),
      ),
      builder: (context, child) {
        return Directionality(
          textDirection: currentLang.textDirection,
          child: child ?? const SizedBox.shrink(),
        );
      },
      home: MainShell(
        languageCode: _languageCode,
        onLanguageChanged: _changeLanguage,
      ),
    );
  }
}

class MainShell extends StatefulWidget {
  final String languageCode;
  final Future<void> Function(String code) onLanguageChanged;

  const MainShell({
    super.key,
    required this.languageCode,
    required this.onLanguageChanged,
  });

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _currentTab = 0;
  String _pendingAnimalKey = 'general';
  String? _pendingPrompt;
  int _triggerTicket = 0;

  String _tr(String key) => AppTranslations.t(widget.languageCode, key);

  void _openAskAI(String animalKey, String? starterPrompt) {
    setState(() {
      _pendingAnimalKey = animalKey;
      _pendingPrompt = starterPrompt;
      _triggerTicket++;
      _currentTab = 2;
    });
  }

  void _showLanguagePicker() {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        return Container(
          height: MediaQuery.of(ctx).size.height * 0.72,
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
          ),
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
          child: Column(
            children: [
              Container(
                width: 44,
                height: 5,
                decoration: BoxDecoration(
                  color: Colors.grey.shade300,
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
                          const Color(0xFF0F766E).withValues(alpha: 0.08),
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
                              color: Color(0xFF0F766E),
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

  @override
  Widget build(BuildContext context) {
    final currentLang = AppTranslations.getLanguage(widget.languageCode);

    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                color: const Color(0xFF0F766E).withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Center(
                child: Text('🐓', style: TextStyle(fontSize: 18)),
              ),
            ),
            const SizedBox(width: 10),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _tr('app_title'),
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                    height: 1.1,
                  ),
                ),
                Text(
                  'Ajm Apps',
                  style: TextStyle(
                    fontSize: 10.5,
                    color: Colors.grey.shade600,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ],
        ),
        actions: [
          Padding(
            padding: const EdgeInsetsDirectional.only(end: 10),
            child: ActionChip(
              avatar: Text(currentLang.flag, style: const TextStyle(fontSize: 15)),
              label: Text(
                currentLang.code.toUpperCase(),
                style: const TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w800,
                ),
              ),
              onPressed: _showLanguagePicker,
            ),
          ),
        ],
      ),
      body: IndexedStack(
        index: _currentTab,
        children: [
          HomeScreen(
            languageCode: widget.languageCode,
            onAskAI: _openAskAI,
            onOpenEggTracker: () => setState(() => _currentTab = 1),
          ),
          EggTrackerScreen(
            languageCode: widget.languageCode,
            onAskAI: _openAskAI,
          ),
          AIChatScreen(
            languageCode: widget.languageCode,
            pendingAnimalKey: _pendingAnimalKey,
            pendingPrompt: _pendingPrompt,
            triggerTicket: _triggerTicket,
          ),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _currentTab,
        onDestinationSelected: (index) => setState(() => _currentTab = index),
        backgroundColor: Colors.white,
        destinations: [
          NavigationDestination(
            icon: const Icon(Icons.agriculture_outlined),
            selectedIcon: const Icon(Icons.agriculture_rounded),
            label: _tr('tab_home'),
          ),
          NavigationDestination(
            icon: const Icon(Icons.egg_outlined),
            selectedIcon: const Icon(Icons.egg_rounded),
            label: _tr('tab_hatch'),
          ),
          NavigationDestination(
            icon: const Icon(Icons.auto_awesome_outlined),
            selectedIcon: const Icon(Icons.auto_awesome_rounded),
            label: _tr('tab_ai'),
          ),
        ],
      ),
    );
  }
}
