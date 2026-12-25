import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_tts/flutter_tts.dart';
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
  late final AnimationController _blinkCtrl;

  _VoiceState _state = _VoiceState.connecting;
  bool _callActive = true;
  bool _muted = false;
  bool _sttReady = false;
  bool _isProcessingQuery = false;

  double _soundLevel = 0.0;
  String _liveTranscript = '';
  String _aiCaption = '';
  int _callSeconds = 0;

  Timer? _callTimer;
  Timer? _blinkTimer;
  Timer? _restartListenTimer;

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

    _blinkCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 170),
    );

    _scheduleNextBlink();
    _callTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted && _callActive) {
        setState(() => _callSeconds++);
      }
    });

    _startCall();
  }

  void _scheduleNextBlink() {
    _blinkTimer?.cancel();
    final delayMs = 2600 + math.Random().nextInt(2200);
    _blinkTimer = Timer(Duration(milliseconds: delayMs), () async {
      if (!mounted || !_callActive) return;
      try {
        await _blinkCtrl.forward();
        await _blinkCtrl.reverse();
      } catch (_) {}
      if (mounted && _callActive) _scheduleNextBlink();
    });
  }

  String _localeForSpeech(String code) {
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

  Future<void> _configureTts() async {
    try {
      await _tts.setLanguage(_localeForSpeech(widget.languageCode));
      await _tts.setSpeechRate(0.49);
      await _tts.setVolume(1.0);
      await _tts.setPitch(0.95);
      await _tts.awaitSpeakCompletion(true);
    } catch (_) {}
  }

  Future<void> _initSpeech() async {
    try {
      _sttReady = await _speech.initialize(
        onStatus: _handleSpeechStatus,
        onError: (_) {
          if (!mounted || !_callActive || _muted) return;
          if (_state == _VoiceState.listening) {
            _queueRestartListening(delayMs: 900);
          }
        },
      );
    } catch (_) {
      _sttReady = false;
    }
  }

  void _handleSpeechStatus(String status) {
    if (!mounted || !_callActive || _muted || _isProcessingQuery) return;
    if ((status == 'done' || status == 'notListening') &&
        _state == _VoiceState.listening) {
      _queueRestartListening(delayMs: 500);
    }
  }

  void _queueRestartListening({int delayMs = 450}) {
    _restartListenTimer?.cancel();
    _restartListenTimer = Timer(Duration(milliseconds: delayMs), () {
      if (!mounted || !_callActive || _muted || _isProcessingQuery) return;
      if (_state == _VoiceState.listening && !_speech.isListening) {
        _startListening();
      }
    });
  }

  Future<void> _startCall() async {
    await _configureTts();
    await _initSpeech();
    if (!mounted || !_callActive) return;

    // Auto welcome greeting first — mic opens automatically right after!
    final welcome = _welcomeMessage();
    await _speakText(welcome);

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
      await _speech.stop();
    } catch (_) {}

    if (!mounted || !_callActive) return;
    setState(() {
      _state = _VoiceState.speaking;
      _aiCaption = text;
      _soundLevel = 0.0;
    });

    try {
      await _tts.speak(text);
    } catch (_) {}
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
        _aiCaption =
            'Microphone permission is needed. Please allow Mic access in settings.';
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
        localeId: _localeForSpeech(widget.languageCode),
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
        _queueRestartListening(delayMs: 800);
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
        await _speech.stop();
      } catch (_) {}

      await _askAndSpeak(words);
      _isProcessingQuery = false;

      if (mounted && _callActive && !_muted) {
        await _startListening();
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

    // Connected to app features so the AI answers questions about FarmAI itself too!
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
        _aiCaption = 'Could not reach FarmAI right now. Please try again.';
      });
      await Future<void>.delayed(const Duration(seconds: 2));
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
        await _speech.stop();
      } catch (_) {}
    }
  }

  Future<void> _interruptAndListen() async {
    SoundService.play(SoundEffect.tap);
    try {
      await _tts.stop();
    } catch (_) {}
    if (!mounted || !_callActive) return;
    setState(() => _muted = false);
    if (!_isProcessingQuery) {
      await _startListening();
    }
  }

  Future<void> _endCall() async {
    if (!_callActive) return;
    _callActive = false;
    _restartListenTimer?.cancel();
    _blinkTimer?.cancel();
    _callTimer?.cancel();
    SoundService.play(SoundEffect.delete);

    try {
      await _speech.stop();
      await _speech.cancel();
    } catch (_) {}
    try {
      await _tts.stop();
    } catch (_) {}

    if (mounted) Navigator.pop(context);
  }

  @override
  void dispose() {
    _callActive = false;
    _restartListenTimer?.cancel();
    _blinkTimer?.cancel();
    _callTimer?.cancel();
    try {
      _speech.stop();
      _speech.cancel();
    } catch (_) {}
    try {
      _tts.stop();
    } catch (_) {}
    _orbitCtrl.dispose();
    _talkCtrl.dispose();
    _blinkCtrl.dispose();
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
        return 'LISTENING • MIC LIVE';
      case _VoiceState.thinking:
        return 'THINKING...';
      case _VoiceState.speaking:
        return 'SPEAKING...';
      case _VoiceState.muted:
        return 'MIC MUTED';
      case _VoiceState.error:
        return 'CHECK MIC / NETWORK';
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
              // Top Call Header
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
                        fontSize: 14,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 10),
              const Text(
                'FarmAI Vet Live',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 23,
                  fontWeight: FontWeight.w900,
                ),
              ),
              Text(
                'AJM App Labs Voice Assistant',
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.68),
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                ),
              ),

              // === 3D ANIMATED TALKING HEAD WITH COLORFUL AURA RINGS ===
              Expanded(
                child: Center(
                  child: AnimatedBuilder(
                    animation: Listenable.merge(
                      [_orbitCtrl, _talkCtrl, _blinkCtrl],
                    ),
                    builder: (context, _) {
                      final orbit = _orbitCtrl.value * math.pi * 2;
                      final talkWave = _state == _VoiceState.speaking
                          ? Curves.easeInOut.transform(_talkCtrl.value)
                          : 0.0;
                      final breath =
                          (math.sin(orbit) + 1) * 0.5; // 0..1 smooth pulse

                      final activeBoost = _state == _VoiceState.listening
                          ? _soundLevel
                          : (_state == _VoiceState.speaking
                              ? talkWave * 0.85
                              : breath * 0.35);

                      final headTilt = _state == _VoiceState.thinking
                          ? math.sin(orbit) * 0.05
                          : (_state == _VoiceState.speaking
                              ? math.sin(talkWave * math.pi) * 0.025
                              : 0.0);
                      final headFloatY =
                          math.sin(orbit) * (_state == _VoiceState.speaking ? -6 : -4);
                      final headScale = 1.0 + (activeBoost * 0.035);

                      return SizedBox(
                        width: 310,
                        height: 310,
                        child: Stack(
                          alignment: Alignment.center,
                          children: [
                            // Colorful Rotating Multi-Angle Aura Painter
                            CustomPaint(
                              size: const Size(310, 310),
                              painter: _VoiceAuraPainter(
                                angle: orbit,
                                primaryColor: primary,
                                secondaryColor: secondary,
                                energy: activeBoost,
                                isThinking: _state == _VoiceState.thinking,
                              ),
                            ),

                            // Animated 3D Vet Head + Eyelids + Lip Pulse + Earpiece LED
                            Transform.translate(
                              offset: Offset(0, headFloatY),
                              child: Transform.rotate(
                                angle: headTilt,
                                child: Transform.scale(
                                  scale: headScale,
                                  child: SizedBox(
                                    width: 240,
                                    height: 240,
                                    child: Stack(
                                      fit: StackFit.expand,
                                      children: [
                                        Image.asset(
                                          'assets/images/ai_head.png',
                                          fit: BoxFit.contain,
                                          gaplessPlayback: true,
                                          errorBuilder: (_, __, ___) =>
                                              const Center(
                                            child: Text(
                                              '🧑‍⚕️',
                                              style: TextStyle(fontSize: 110),
                                            ),
                                          ),
                                        ),

                                        // Live Blinking Eyelids & Speaking Mouth & Earpiece Mic Glow
                                        CustomPaint(
                                          painter: _FaceOverlayPainter(
                                            blink: _blinkCtrl.value,
                                            mouthOpen: talkWave,
                                            isListening:
                                                _state == _VoiceState.listening,
                                            isSpeaking:
                                                _state == _VoiceState.speaking,
                                            glowColor: primary,
                                            pulse: breath,
                                          ),
                                        ),
                                      ],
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
                    height: 36,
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
                          height: (amp.clamp(0.14, 1.0) * 32),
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
              const SizedBox(height: 14),

              // Live Spoken / AI Caption Glass Card
              Container(
                width: double.infinity,
                margin: const EdgeInsets.symmetric(horizontal: 18),
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 14,
                ),
                constraints: const BoxConstraints(minHeight: 74, maxHeight: 130),
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.30),
                  borderRadius: BorderRadius.circular(22),
                  border: Border.all(
                    color: primary.withValues(alpha: 0.35),
                  ),
                ),
                child: SingleChildScrollView(
                  child: Column(
                    children: [
                      if (_state == _VoiceState.listening &&
                          _liveTranscript.isNotEmpty)
                        Text(
                          '“$_liveTranscript”',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: primary,
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                          ),
                        )
                      else
                        Text(
                          _aiCaption.isNotEmpty
                              ? _aiCaption
                              : 'Speak naturally — your FarmAI Vet is listening...',
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 14.5,
                            height: 1.4,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 22),

              // Bottom Call Controls (Mute | END CALL | Interrupt/Speak)
              Padding(
                padding: const EdgeInsets.fromLTRB(28, 0, 28, 28),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    _CallRoundButton(
                      icon: _muted
                          ? Icons.mic_off_rounded
                          : Icons.mic_rounded,
                      bgColor: _muted
                          ? Colors.white
                          : Colors.white.withValues(alpha: 0.16),
                      iconColor: _muted ? const Color(0xFF0F172A) : Colors.white,
                      size: 58,
                      onTap: _toggleMute,
                    ),
                    // Big Red Hang Up Button (immediately turns mic OFF!)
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

    // Soft radial ambient glow behind character head
    final glowRadius = 112 + (energy * 42);
    final glowPaint = Paint()
      ..shader = RadialGradient(
        colors: [
          primaryColor.withValues(alpha: 0.38 + energy * 0.25),
          secondaryColor.withValues(alpha: 0.16),
          Colors.transparent,
        ],
      ).createShader(Rect.fromCircle(center: center, radius: glowRadius));
    canvas.drawCircle(center, glowRadius, glowPaint);

    // Expanding sonar wave rings
    for (var i = 0; i < 2; i++) {
      final waveRadius = 118 + (i * 22) + (energy * 26);
      final ringPaint = Paint()
        ..color = primaryColor.withValues(
          alpha: (0.45 - i * 0.18 + energy * 0.2).clamp(0.08, 0.75),
        )
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.0;
      canvas.drawCircle(center, waveRadius, ringPaint);
    }

    // Rotating colorful gradient arc ring (fast orbital feel in Thinking state!)
    final arcRect = Rect.fromCircle(center: center, radius: 130);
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

class _FaceOverlayPainter extends CustomPainter {
  final double blink;
  final double mouthOpen;
  final bool isListening;
  final bool isSpeaking;
  final Color glowColor;
  final double pulse;

  _FaceOverlayPainter({
    required this.blink,
    required this.mouthOpen,
    required this.isListening,
    required this.isSpeaking,
    required this.glowColor,
    required this.pulse,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    // 1. Live Blinking Eyelids aligned to ai_head.png round glasses
    if (blink > 0.04) {
      final lidPaint = Paint()..color = const Color(0xFFE7A280);
      final lashPaint = Paint()
        ..color = const Color(0xFF5A3727)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.0
        ..strokeCap = StrokeCap.round;

      final eyeCenters = [
        Offset(w * 0.415, h * 0.432),
        Offset(w * 0.585, h * 0.432),
      ];
      final lidHeight = h * 0.082 * blink;
      final lidWidth = w * 0.095;

      for (final c in eyeCenters) {
        final rect = Rect.fromCenter(
          center: c,
          width: lidWidth,
          height: lidHeight,
        );
        canvas.drawOval(rect, lidPaint);
        canvas.drawLine(
          Offset(c.dx - lidWidth * 0.42, c.dy + lidHeight * 0.05),
          Offset(c.dx + lidWidth * 0.42, c.dy + lidHeight * 0.05),
          lashPaint,
        );
      }
    }

    // 2. Subtle Animated Speaking Mouth Pulse right beneath the white mustache
    if (isSpeaking && mouthOpen > 0.08) {
      final mouthCenter = Offset(w * 0.498, h * 0.616);
      final mouthW = w * (0.095 + mouthOpen * 0.025);
      final mouthH = h * (0.012 + mouthOpen * 0.042);

      final innerMouth = Paint()..color = const Color(0xFF7F1D1D);
      final lipOutline = Paint()
        ..color = const Color(0xFFC24136).withValues(alpha: 0.65)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6;

      final rect = Rect.fromCenter(
        center: mouthCenter,
        width: mouthW,
        height: mouthH,
      );
      canvas.drawOval(rect, innerMouth);
      canvas.drawOval(rect, lipOutline);
    }

    // 3. Live Glowing Earpiece Mic LED on Grandpa Vet's green ear-mic!
    final micPos = Offset(w * 0.785, h * 0.482);
    final ledRadius = isListening ? (5.5 + pulse * 4.5) : 3.5;
    final ledPaint = Paint()
      ..color = (isListening ? const Color(0xFF38BDF8) : glowColor)
          .withValues(alpha: isListening ? 0.55 + pulse * 0.35 : 0.4);
    canvas.drawCircle(micPos, ledRadius, ledPaint);

    final corePaint = Paint()
      ..color = isListening ? const Color(0xFFE0F2FE) : glowColor;
    canvas.drawCircle(micPos, isListening ? 3.2 : 2.0, corePaint);
  }

  @override
  bool shouldRepaint(covariant _FaceOverlayPainter oldDelegate) =>
      oldDelegate.blink != blink ||
      oldDelegate.mouthOpen != mouthOpen ||
      oldDelegate.isListening != isListening ||
      oldDelegate.isSpeaking != isSpeaking ||
      oldDelegate.pulse != pulse ||
      oldDelegate.glowColor != glowColor;
}
