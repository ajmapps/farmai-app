import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:speech_to_text/speech_recognition_error.dart';
import 'package:speech_to_text/speech_recognition_result.dart';
import 'package:speech_to_text/speech_to_text.dart';

import '../l10n/app_translations.dart';
import '../models/user_model.dart';
import '../services/farm_ai_service.dart';
import '../services/sound_service.dart';

enum _VoiceState {
  connecting,
  listening,
  thinking,
  speaking,
  muted,
  error,
}

class VoiceCallScreen extends StatefulWidget {
  final String languageCode;
  final FarmUser? user;

  const VoiceCallScreen({
    super.key,
    required this.languageCode,
    this.user,
  });

  @override
  State<VoiceCallScreen> createState() => _VoiceCallScreenState();
}

class _VoiceCallScreenState extends State<VoiceCallScreen>
    with TickerProviderStateMixin {
  final SpeechToText _speech = SpeechToText();
  final FlutterTts _tts = FlutterTts();

  late final AnimationController _orbitCtrl;
  late final AnimationController _talkCtrl;

  _VoiceState _state = _VoiceState.connecting;
  bool _callActive = true;
  bool _muted = false;
  bool _showCaptions = false; // Clean screen by default — toggle with top CC button!
  bool _sttReady = false;
  bool _isProcessingQuery = false;

  String _resolvedSpeechLocale = 'en_US';
  double _soundLevel = 0.0;
  String _liveTranscript = '';
  String _aiCaption = '';
  int _callSeconds = 0;

  Timer? _callTimer;
  Timer? _restartListenTimer;
  Completer<void>? _ttsCompleter;

  @override
  void initState() {
    super.initState();

    _orbitCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2800),
    )..repeat();

    _talkCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 280),
    )..repeat(reverse: true);

    _callTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted && _callActive) {
        setState(() => _callSeconds++);
      }
    });

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _startCall();
    });
  }

  String _preferredLocaleTag(String code) {
    switch (code) {
      case 'ur':
      case 'ur_Latn':
        return 'ur-PK';
      case 'ar':
        return 'ar-SA';
      case 'hi':
        return 'hi-IN';
      case 'fa':
        return 'fa-IR';
      case 'tr':
        return 'tr-TR';
      case 'bn':
        return 'bn-BD';
      case 'id':
        return 'id-ID';
      case 'ms':
        return 'ms-MY';
      case 'fr':
        return 'fr-FR';
      case 'es':
        return 'es-ES';
      case 'de':
        return 'de-DE';
      case 'pt':
        return 'pt-BR';
      case 'ru':
        return 'ru-RU';
      default:
        return 'en-US';
    }
  }

  String _welcomeMessage() {
    final name = widget.user?.name.trim();
    final hasName = name != null && name.isNotEmpty;

    switch (widget.languageCode) {
      case 'ur':
        return hasName
            ? 'السلام علیکم $name! میں فارم اے آئی ڈاکٹر ہوں، بتائیں آج کیا مدد کروں؟'
            : 'السلام علیکم! میں فارم اے آئی ڈاکٹر ہوں، بتائیں آج کیا مدد کروں؟';
      case 'ur_Latn':
        return hasName
            ? 'Assalam-o-Alaikum $name! Main FarmAI doctor hoon, batayein aaj kya madad karoon?'
            : 'Assalam-o-Alaikum! Main FarmAI doctor hoon, batayein aaj kya madad karoon?';
      case 'ar':
        return hasName
            ? 'السلام عليكم $name! أنا طبيب فارم إيه آي، كيف أساعدك اليوم؟'
            : 'السلام عليكم! أنا طبيب فارم إيه آي، كيف أساعدك اليوم؟';
      case 'hi':
        return hasName
            ? 'नमस्ते $name! मैं फार्म एआई डॉक्टर हूँ, बताइए आज क्या मदद करूँ?'
            : 'नमस्ते! मैं फार्म एआई डॉक्टर हूँ, बताइए आज क्या मदद करूँ?';
      case 'es':
        return hasName
            ? '¡Hola $name! Soy el doctor FarmAI, ¿cómo te ayudo hoy?'
            : '¡Hola! Soy el doctor FarmAI, ¿cómo te ayudo hoy?';
      default:
        return hasName
            ? 'Assalam-o-Alaikum $name! I am your FarmAI vet. How can I help your farm today?'
            : 'Assalam-o-Alaikum! I am your FarmAI vet. How can I help your farm today?';
    }
  }

  void _completePendingTts() {
    final c = _ttsCompleter;
    if (c != null && !c.isCompleted) {
      c.complete();
    }
  }

  Future<void> _configureTts() async {
    try {
      _tts.setCompletionHandler(_completePendingTts);
      _tts.setErrorHandler((_) => _completePendingTts());
      _tts.setCancelHandler(_completePendingTts);

      await _tts
          .setLanguage(_preferredLocaleTag(widget.languageCode))
          .timeout(const Duration(seconds: 2), onTimeout: () => 0);
      await _tts
          .setSpeechRate(0.49)
          .timeout(const Duration(seconds: 2), onTimeout: () => 0);
      await _tts
          .setVolume(1.0)
          .timeout(const Duration(seconds: 2), onTimeout: () => 0);
      await _tts
          .setPitch(0.95)
          .timeout(const Duration(seconds: 2), onTimeout: () => 0);
      await _tts
          .awaitSpeakCompletion(false)
          .timeout(const Duration(seconds: 2), onTimeout: () => 0);
    } catch (_) {
      try {
        await _tts
            .setLanguage('en-US')
            .timeout(const Duration(seconds: 2), onTimeout: () => 0);
      } catch (_) {}
    }
  }

  Future<void> _initSpeech() async {
    try {
      _sttReady = await _speech
          .initialize(
            onStatus: _handleSpeechStatus,
            onError: _handleSpeechError,
          )
          .timeout(const Duration(seconds: 4), onTimeout: () => false);

      if (_sttReady) {
        final desired = _preferredLocaleTag(widget.languageCode)
            .toLowerCase()
            .replaceAll('-', '_');
        final desiredLang = desired.split('_').first;

        try {
          final locales = await _speech
              .locales()
              .timeout(const Duration(seconds: 2), onTimeout: () => []);
          String? exact;
          String? sameLang;
          String? english;

          for (final loc in locales) {
            final id = loc.localeId.toLowerCase().replaceAll('-', '_');
            if (id == desired) exact ??= loc.localeId;
            if (id.startsWith('${desiredLang}_')) sameLang ??= loc.localeId;
            if (id.startsWith('en_')) english ??= loc.localeId;
          }

          _resolvedSpeechLocale = exact ??
              sameLang ??
              english ??
              (locales.isNotEmpty ? locales.first.localeId : 'en_US');
        } catch (_) {
          _resolvedSpeechLocale = 'en_US';
        }
      }
    } catch (_) {
      _sttReady = false;
    }
  }

  void _handleSpeechError(SpeechRecognitionError error) {
    if (!mounted || !_callActive || _muted || _isProcessingQuery) return;
    if (_state == _VoiceState.listening) {
      if (error.errorMsg == 'error_permission') {
        setState(() {
          _state = _VoiceState.error;
          _aiCaption = 'Please allow Microphone permission in Phone Settings.';
        });
        return;
      }
      _queueRestartListening(delayMs: 900);
    }
  }

  void _handleSpeechStatus(String status) {
    if (!mounted || !_callActive || _muted || _isProcessingQuery) return;
    if ((status == 'done' || status == 'notListening') &&
        _state == _VoiceState.listening) {
      _queueRestartListening(delayMs: 550);
    }
  }

  void _queueRestartListening({int delayMs = 500}) {
    _restartListenTimer?.cancel();
    _restartListenTimer = Timer(Duration(milliseconds: delayMs), () {
      if (!mounted || !_callActive || _muted || _isProcessingQuery) return;
      if (_state == _VoiceState.listening && !_speech.isListening) {
        _startListening();
      }
    });
  }

  Future<void> _startCall() async {
    // Run TTS setup first with strict timeout so Connecting NEVER hangs!
    await _configureTts();
    if (!mounted || !_callActive) return;

    // Immediately greet user while STT prepares cleanly in parallel!
    final sttInitFuture = _initSpeech();
    await _speakText(_welcomeMessage());
    await sttInitFuture.timeout(
      const Duration(seconds: 3),
      onTimeout: () {},
    );

    if (!mounted || !_callActive) return;

    // Let Android release audio focus cleanly before activating Mic.
    await Future<void>.delayed(const Duration(milliseconds: 350));
    if (!mounted || !_callActive) return;

    if (!_muted) {
      await _startListening();
    } else {
      setState(() => _state = _VoiceState.muted);
    }
  }

  Future<void> _speakText(String text) async {
    if (!mounted || !_callActive) return;
    _restartListenTimer?.cancel();
    try {
      await _speech.stop().timeout(const Duration(seconds: 2), onTimeout: () {});
    } catch (_) {}

    if (!mounted || !_callActive) return;
    setState(() {
      _state = _VoiceState.speaking;
      _aiCaption = text;
      _soundLevel = 0.0;
    });

    final completer = Completer<void>();
    _ttsCompleter = completer;

    // Safety timer guarantees call moves on even if an OEM TTS skips callback!
    final maxMs = (2400 + text.length * 75).clamp(3200, 12000);
    try {
      await _tts
          .speak(text)
          .timeout(const Duration(seconds: 3), onTimeout: () => 0);
      await completer.future.timeout(
        Duration(milliseconds: maxMs),
        onTimeout: () {},
      );
    } catch (_) {
      await Future<void>.delayed(const Duration(seconds: 2));
    } finally {
      _completePendingTts();
    }
  }

  Future<void> _startListening() async {
    if (!mounted || !_callActive || _muted || _isProcessingQuery) return;

    if (!_sttReady) {
      await _initSpeech();
    }
    if (!mounted || !_callActive || _muted) return;

    if (!_sttReady) {
      setState(() {
        _state = _VoiceState.error;
        _aiCaption = 'Please allow Microphone permission in Phone Settings.';
      });
      return;
    }

    setState(() {
      _state = _VoiceState.listening;
      _liveTranscript = '';
    });

    try {
      await _speech.listen(
        onResult: _onSpeechResult,
        onSoundLevelChange: (level) {
          if (!mounted || !_callActive) return;
          final norm = ((level + 2.0) / 12.0).clamp(0.0, 1.0);
          setState(() => _soundLevel = norm);
        },
        localeId: _resolvedSpeechLocale,
        listenFor: const Duration(seconds: 30),
        pauseFor: const Duration(seconds: 2),
        listenOptions: SpeechListenOptions(
          listenMode: ListenMode.dictation,
          partialResults: true,
          cancelOnError: false,
        ),
      );
    } catch (_) {
      if (mounted && _callActive && !_muted) {
        _queueRestartListening(delayMs: 850);
      }
    }
  }

  Future<void> _onSpeechResult(SpeechRecognitionResult result) async {
    if (!mounted || !_callActive || _muted) return;
    final words = result.recognizedWords.trim();
    if (words.isNotEmpty) {
      setState(() => _liveTranscript = words);
    }

    if (result.finalResult && words.isNotEmpty && !_isProcessingQuery) {
      _isProcessingQuery = true;
      _restartListenTimer?.cancel();
      try {
        await _speech.stop().timeout(const Duration(seconds: 2), onTimeout: () {});
      } catch (_) {}

      await _askAndSpeak(words);
      _isProcessingQuery = false;

      if (mounted && _callActive && !_muted) {
        await Future<void>.delayed(const Duration(milliseconds: 350));
        if (mounted && _callActive && !_muted) {
          await _startListening();
        }
      }
    }
  }

  String _cleanPlainText(String input) {
    return input
        .replaceAll(RegExp(r'```[\s\S]*?```'), '')
        .replaceAll(RegExp(r'\*\*(.*?)\*\*'), r'$1')
        .replaceAll(RegExp(r'\*(.*?)\*'), r'$1')
        .replaceAll(RegExp(r'__(.*?)__'), r'$1')
        .replaceAll(RegExp(r'`([^`]*)`'), r'$1')
        .replaceAll(RegExp(r'^#{1,6}\s*', multiLine: true), '')
        .replaceAll(RegExp(r'^\s*[-*]\s+', multiLine: true), ' ')
        .trim();
  }

  Future<void> _askAndSpeak(String spokenText) async {
    if (!mounted || !_callActive) return;

    setState(() {
      _state = _VoiceState.thinking;
      _soundLevel = 0.0;
    });

    final lang = AppTranslations.getLanguage(widget.languageCode);
    final userName = widget.user?.name ?? 'farmer';

    final contextPrompt =
        'User "$userName" is on a live FarmAI voice call. '
        'Reply in 1 to 3 very short, warm, spoken plain sentences (no bullets or symbols). '
        'FarmAI app info (only share if asked about the app): FarmAI by AJM App Labs helps with 100% Halal livestock '
        '(hen, rooster, goat, cow, sheep, buffalo, duck), a 21-day egg hatching tracker, camera/gallery animal photo checkup, '
        '15 languages with full RTL, light/dark themes, cloud profile sync, and this live AI Vet voice call. '
        'User said: "$spokenText"';

    try {
      final raw = await FarmAIService.askFarmAI(
        prompt: contextPrompt,
        animalKey: 'general',
        languageName: lang.name,
        languageCode: lang.code,
      );
      if (!mounted || !_callActive) return;

      final clean = _cleanPlainText(raw);
      await _speakText(clean.isEmpty ? raw : clean);
    } catch (e) {
      if (!mounted || !_callActive) return;
      SoundService.play(SoundEffect.error);
      setState(() {
        _state = _VoiceState.error;
        _aiCaption = e.toString();
      });
      await Future<void>.delayed(const Duration(seconds: 3));
    }
  }

  Future<void> _toggleMute() async {
    SoundService.play(SoundEffect.tap);
    if (_muted) {
      setState(() => _muted = false);
      if (!_isProcessingQuery && _state != _VoiceState.speaking) {
        await _startListening();
      }
    } else {
      setState(() {
        _muted = true;
        _soundLevel = 0.0;
        if (_state == _VoiceState.listening) {
          _state = _VoiceState.muted;
        }
      });
      _restartListenTimer?.cancel();
      try {
        await _speech.stop().timeout(const Duration(seconds: 2), onTimeout: () {});
      } catch (_) {}
    }
  }

  Future<void> _interruptAndListen() async {
    SoundService.play(SoundEffect.tap);
    _completePendingTts();
    try {
      await _tts.stop().timeout(const Duration(seconds: 2), onTimeout: () => 0);
    } catch (_) {}
    if (!mounted || !_callActive) return;
    setState(() => _muted = false);
    if (!_isProcessingQuery) {
      await Future<void>.delayed(const Duration(milliseconds: 220));
      if (mounted && _callActive) await _startListening();
    }
  }

  Future<void> _endCall() async {
    if (!_callActive) return;
    _callActive = false;
    _restartListenTimer?.cancel();
    _callTimer?.cancel();
    _completePendingTts();
    SoundService.play(SoundEffect.delete);

    try {
      await _speech.stop().timeout(const Duration(seconds: 1), onTimeout: () {});
      await _speech.cancel().timeout(const Duration(seconds: 1), onTimeout: () {});
    } catch (_) {}
    try {
      await _tts.stop().timeout(const Duration(seconds: 1), onTimeout: () => 0);
    } catch (_) {}

    if (mounted) Navigator.pop(context);
  }

  @override
  void dispose() {
    _callActive = false;
    _restartListenTimer?.cancel();
    _callTimer?.cancel();
    _completePendingTts();
    try {
      _speech.stop();
      _speech.cancel();
    } catch (_) {}
    try {
      _tts.stop();
    } catch (_) {}
    _orbitCtrl.dispose();
    _talkCtrl.dispose();
    super.dispose();
  }

  Color _primaryColor() {
    switch (_state) {
      case _VoiceState.connecting:
        return const Color(0xFFFDE047);
      case _VoiceState.listening:
        return const Color(0xFF38BDF8);
      case _VoiceState.thinking:
        return const Color(0xFFA855F7);
      case _VoiceState.speaking:
        return const Color(0xFF4ADE80);
      case _VoiceState.muted:
        return const Color(0xFF94A3B8);
      case _VoiceState.error:
        return const Color(0xFFF87171);
    }
  }

  Color _secondaryColor() {
    switch (_state) {
      case _VoiceState.connecting:
        return const Color(0xFF22C55E);
      case _VoiceState.listening:
        return const Color(0xFF0284C7);
      case _VoiceState.thinking:
        return const Color(0xFF6366F1);
      case _VoiceState.speaking:
        return const Color(0xFFFDE047);
      case _VoiceState.muted:
        return const Color(0xFF475569);
      case _VoiceState.error:
        return const Color(0xFFDC2626);
    }
  }

  List<Color> _bgGradient() {
    switch (_state) {
      case _VoiceState.connecting:
        return const [Color(0xFF062C1E), Color(0xFF0D4A2E), Color(0xFF061E14)];
      case _VoiceState.listening:
        return const [Color(0xFF041D33), Color(0xFF083E66), Color(0xFF041828)];
      case _VoiceState.thinking:
        return const [Color(0xFF1F0A3D), Color(0xFF3B126E), Color(0xFF140726)];
      case _VoiceState.speaking:
        return const [Color(0xFF052B17), Color(0xFF0F5E2B), Color(0xFF062413)];
      case _VoiceState.muted:
        return const [Color(0xFF0F172A), Color(0xFF1E293B), Color(0xFF0B1220)];
      case _VoiceState.error:
        return const [Color(0xFF3B0A0A), Color(0xFF631717), Color(0xFF240606)];
    }
  }

  String _statusLabel() {
    switch (_state) {
      case _VoiceState.connecting:
        return 'CONNECTING...';
      case _VoiceState.listening:
        return 'LISTENING';
      case _VoiceState.thinking:
        return 'THINKING...';
      case _VoiceState.speaking:
        return 'SPEAKING...';
      case _VoiceState.muted:
        return 'MUTED';
      case _VoiceState.error:
        return 'MIC / NETWORK';
    }
  }

  String _formattedDuration() {
    final mins = (_callSeconds ~/ 60).toString().padLeft(2, '0');
    final secs = (_callSeconds % 60).toString().padLeft(2, '0');
    return '$mins:$secs';
  }

  @override
  Widget build(BuildContext context) {
    final primary = _primaryColor();
    final secondary = _secondaryColor();
    final lang = AppTranslations.getLanguage(widget.languageCode);

    return Scaffold(
      body: AnimatedContainer(
        duration: const Duration(milliseconds: 520),
        curve: Curves.easeInOut,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: _bgGradient(),
          ),
        ),
        child: SafeArea(
          child: Column(
            children: [
              // Top Bar: Status Pill | Timer | CC Toggle Button
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: primary.withValues(alpha: 0.16),
                        borderRadius: BorderRadius.circular(22),
                        border: Border.all(
                          color: primary.withValues(alpha: 0.55),
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            width: 8,
                            height: 8,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: primary,
                            ),
                          ),
                          const SizedBox(width: 7),
                          Text(
                            _statusLabel(),
                            style: TextStyle(
                              color: primary,
                              fontWeight: FontWeight.w900,
                              fontSize: 11,
                              letterSpacing: 0.8,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const Spacer(),
                    Text(
                      '${lang.flag}  ${_formattedDuration()}',
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w800,
                        fontSize: 13.5,
                      ),
                    ),
                    const SizedBox(width: 10),

                    // Sleek Top CC (Closed Captions) Toggle Pill
                    GestureDetector(
                      onTap: () {
                        SoundService.play(SoundEffect.tap);
                        setState(() => _showCaptions = !_showCaptions);
                      },
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 220),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: _showCaptions
                              ? primary
                              : Colors.white.withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(
                            color: _showCaptions
                                ? primary
                                : Colors.white.withValues(alpha: 0.4),
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.closed_caption_rounded,
                              size: 16,
                              color: _showCaptions
                                  ? const Color(0xFF0F172A)
                                  : Colors.white,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              'CC',
                              style: TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w900,
                                color: _showCaptions
                                    ? const Color(0xFF0F172A)
                                    : Colors.white,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              const Text(
                'FarmAI Vet Live',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 24,
                  fontWeight: FontWeight.w900,
                ),
              ),
              Text(
                'AJM App Labs',
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.65),
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                ),
              ),

              // Pure Animated 3D Head + Colorful Multi-Angle Aura Rings
              Expanded(
                child: Center(
                  child: AnimatedBuilder(
                    animation: Listenable.merge([_orbitCtrl, _talkCtrl]),
                    builder: (context, _) {
                      final orbit = _orbitCtrl.value * math.pi * 2;
                      final talkWave = _state == _VoiceState.speaking
                          ? Curves.easeInOut.transform(_talkCtrl.value)
                          : 0.0;
                      final breath = (math.sin(orbit) + 1) * 0.5;

                      final activeBoost = _state == _VoiceState.listening
                          ? _soundLevel
                          : (_state == _VoiceState.speaking
                              ? talkWave * 0.88
                              : breath * 0.35);

                      final headTilt = _state == _VoiceState.thinking
                          ? math.sin(orbit) * 0.06
                          : (_state == _VoiceState.speaking
                              ? math.sin(talkWave * math.pi) * 0.03
                              : math.sin(orbit) * 0.015);
                      final headFloatY = math.sin(orbit) *
                          (_state == _VoiceState.speaking ? -8 : -5);
                      final headScale = 1.0 + (activeBoost * 0.055);

                      return SizedBox(
                        width: 320,
                        height: 320,
                        child: Stack(
                          alignment: Alignment.center,
                          children: [
                            CustomPaint(
                              size: const Size(320, 320),
                              painter: _VoiceAuraPainter(
                                angle: orbit,
                                primaryColor: primary,
                                secondaryColor: secondary,
                                energy: activeBoost,
                                isThinking: _state == _VoiceState.thinking,
                              ),
                            ),
                            Transform.translate(
                              offset: Offset(0, headFloatY),
                              child: Transform.rotate(
                                angle: headTilt,
                                child: Transform.scale(
                                  scale: headScale,
                                  child: Image.asset(
                                    'assets/images/ai_head.png',
                                    width: 248,
                                    height: 248,
                                    fit: BoxFit.contain,
                                    gaplessPlayback: true,
                                    errorBuilder: (_, __, ___) => const Text(
                                      '🧑‍⚕️',
                                      style: TextStyle(fontSize: 112),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                ),
              ),

              // Live Dynamic Waveform Visualizer Bars
              AnimatedBuilder(
                animation: _orbitCtrl,
                builder: (context, _) {
                  final phase = _orbitCtrl.value * math.pi * 2;
                  return SizedBox(
                    height: 38,
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: List.generate(11, (i) {
                        final centerDist = (i - 5).abs() / 5.0;
                        double amp = 0.16;
                        if (_state == _VoiceState.listening) {
                          amp = 0.22 +
                              (0.75 * (_soundLevel + 0.18)) *
                                  (1.0 - centerDist * 0.5) *
                                  ((math.sin(phase * 3 + i * 0.9) + 1) * 0.5);
                        } else if (_state == _VoiceState.speaking) {
                          amp = 0.25 +
                              0.75 *
                                  (1.0 - centerDist * 0.45) *
                                  ((math.sin(phase * 4.5 + i * 1.1) + 1) * 0.5);
                        } else if (_state == _VoiceState.thinking) {
                          amp = 0.2 +
                              0.45 *
                                  ((math.sin(phase * 2.5 - i * 0.7) + 1) * 0.5);
                        }
                        return Container(
                          margin: const EdgeInsets.symmetric(horizontal: 3),
                          width: 5,
                          height: amp.clamp(0.14, 1.0) * 34,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(10),
                            gradient: LinearGradient(
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                              colors: [primary, secondary],
                            ),
                          ),
                        );
                      }),
                    ),
                  );
                },
              ),

              // Optional Caption Card — ONLY visible when top CC button is ON!
              AnimatedSize(
                duration: const Duration(milliseconds: 240),
                curve: Curves.easeOutCubic,
                child: _showCaptions
                    ? Container(
                        width: double.infinity,
                        margin: const EdgeInsets.fromLTRB(18, 16, 18, 0),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 12,
                        ),
                        constraints: const BoxConstraints(maxHeight: 118),
                        decoration: BoxDecoration(
                          color: Colors.black.withValues(alpha: 0.34),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: primary.withValues(alpha: 0.38),
                          ),
                        ),
                        child: SingleChildScrollView(
                          child: Text(
                            _state == _VoiceState.listening &&
                                    _liveTranscript.isNotEmpty
                                ? '“$_liveTranscript”'
                                : (_aiCaption.isNotEmpty
                                    ? _aiCaption
                                    : 'Listening...'),
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: _state == _VoiceState.listening &&
                                      _liveTranscript.isNotEmpty
                                  ? primary
                                  : Colors.white,
                              fontSize: 14,
                              height: 1.4,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      )
                    : const SizedBox.shrink(),
              ),
              const SizedBox(height: 26),

              // Clean Bottom Call Controls (Mute | END CALL | Speak Now)
              Padding(
                padding: const EdgeInsets.fromLTRB(28, 0, 28, 30),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    _CallRoundButton(
                      icon: _muted ? Icons.mic_off_rounded : Icons.mic_rounded,
                      bgColor: _muted
                          ? Colors.white
                          : Colors.white.withValues(alpha: 0.16),
                      iconColor:
                          _muted ? const Color(0xFF0F172A) : Colors.white,
                      size: 58,
                      onTap: _toggleMute,
                    ),
                    _CallRoundButton(
                      icon: Icons.call_end_rounded,
                      bgColor: const Color(0xFFDC2626),
                      iconColor: Colors.white,
                      size: 74,
                      glowColor: const Color(0xFFEF4444),
                      onTap: _endCall,
                    ),
                    _CallRoundButton(
                      icon: Icons.record_voice_over_rounded,
                      bgColor: _state == _VoiceState.speaking
                          ? primary
                          : Colors.white.withValues(alpha: 0.16),
                      iconColor: _state == _VoiceState.speaking
                          ? const Color(0xFF0F172A)
                          : Colors.white,
                      size: 58,
                      onTap: _interruptAndListen,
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

class _CallRoundButton extends StatelessWidget {
  final IconData icon;
  final Color bgColor;
  final Color iconColor;
  final double size;
  final Color? glowColor;
  final VoidCallback onTap;

  const _CallRoundButton({
    required this.icon,
    required this.bgColor,
    required this.iconColor,
    required this.size,
    this.glowColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: bgColor,
          boxShadow: [
            BoxShadow(
              color: (glowColor ?? Colors.black).withValues(alpha: 0.38),
              blurRadius: glowColor != null ? 22 : 10,
              offset: const Offset(0, 5),
            ),
          ],
        ),
        child: Icon(icon, color: iconColor, size: size * 0.44),
      ),
    );
  }
}

class _VoiceAuraPainter extends CustomPainter {
  final double angle;
  final Color primaryColor;
  final Color secondaryColor;
  final double energy;
  final bool isThinking;

  _VoiceAuraPainter({
    required this.angle,
    required this.primaryColor,
    required this.secondaryColor,
    required this.energy,
    required this.isThinking,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);

    final glowRadius = 114 + (energy * 44);
    final glowPaint = Paint()
      ..shader = RadialGradient(
        colors: [
          primaryColor.withValues(alpha: 0.40 + energy * 0.25),
          secondaryColor.withValues(alpha: 0.16),
          Colors.transparent,
        ],
      ).createShader(Rect.fromCircle(center: center, radius: glowRadius));
    canvas.drawCircle(center, glowRadius, glowPaint);

    for (var i = 0; i < 2; i++) {
      final waveRadius = 120 + (i * 22) + (energy * 26);
      final ringPaint = Paint()
        ..color = primaryColor.withValues(
          alpha: (0.45 - i * 0.18 + energy * 0.2).clamp(0.08, 0.75),
        )
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.0;
      canvas.drawCircle(center, waveRadius, ringPaint);
    }

    final arcRect = Rect.fromCircle(center: center, radius: 132);
    final sweepPaint = Paint()
      ..shader = SweepGradient(
        colors: [
          primaryColor,
          secondaryColor,
          primaryColor.withValues(alpha: 0.1),
          primaryColor,
        ],
        transform: GradientRotation(isThinking ? angle * 2.2 : angle),
      ).createShader(arcRect)
      ..style = PaintingStyle.stroke
      ..strokeWidth = isThinking ? 6.5 : 4.5
      ..strokeCap = StrokeCap.round;

    canvas.drawArc(arcRect, angle, math.pi * 1.4, false, sweepPaint);
    canvas.drawArc(
      arcRect,
      angle + math.pi * 1.55,
      math.pi * 0.32,
      false,
      sweepPaint,
    );
  }

  @override
  bool shouldRepaint(covariant _VoiceAuraPainter oldDelegate) =>
      oldDelegate.angle != angle ||
      oldDelegate.energy != energy ||
      oldDelegate.primaryColor != primaryColor ||
      oldDelegate.isThinking != isThinking;
}
