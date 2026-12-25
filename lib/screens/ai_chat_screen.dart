import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:share_plus/share_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../l10n/app_translations.dart';
import '../models/livestock_models.dart';
import '../models/user_model.dart';
import '../services/farm_ai_service.dart';
import '../services/sound_service.dart';

class _IdeaCardData {
  final String emoji;
  final String title;
  final String prompt;
  final String animalKey;
  final List<Color> gradient;

  const _IdeaCardData({
    required this.emoji,
    required this.title,
    required this.prompt,
    required this.animalKey,
    required this.gradient,
  });
}

class AIChatScreen extends StatefulWidget {
  final String languageCode;
  final FarmUser? user;
  final VoidCallback onRequireAuth;
  final String pendingAnimalKey;
  final String? pendingPrompt;
  final int triggerTicket;

  const AIChatScreen({
    super.key,
    required this.languageCode,
    required this.user,
    required this.onRequireAuth,
    required this.pendingAnimalKey,
    this.pendingPrompt,
    required this.triggerTicket,
  });

  @override
  State<AIChatScreen> createState() => _AIChatScreenState();
}

class _AIChatScreenState extends State<AIChatScreen>
    with SingleTickerProviderStateMixin {
  final TextEditingController _inputController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  final FocusNode _inputFocusNode = FocusNode();
  late final AnimationController _ambientCtrl;

  List<ChatMessage> _messages = [];
  String _selectedAnimal = 'general';
  bool _isSending = false;

  // Pending photo attachment (Camera or Gallery)
  String _pendingImageBase64 = '';
  Uint8List? _pendingImageBytes;

  // Active Edit & Resend state
  String? _editingMessageId;

  String _tr(String key) => AppTranslations.t(widget.languageCode, key);

  String? get _storageKey => widget.user != null
      ? 'farmai_chat_${widget.user!.objectId}'
      : null;

  @override
  void initState() {
    super.initState();
    _selectedAnimal = widget.pendingAnimalKey;
    _ambientCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2400),
    )..repeat(reverse: true);
    _loadMessages();
  }

  @override
  void didUpdateWidget(covariant AIChatScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.user?.objectId != widget.user?.objectId) {
      _loadMessages();
    }

    if (oldWidget.triggerTicket != widget.triggerTicket) {
      setState(() => _selectedAnimal = widget.pendingAnimalKey);
      final prompt = widget.pendingPrompt;
      if (prompt != null && prompt.trim().isNotEmpty) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          _sendMessage(prompt.trim());
        });
      }
    }
  }

  Future<void> _loadMessages() async {
    final key = _storageKey;
    if (key == null) {
      if (mounted) setState(() => _messages = []);
      return;
    }

    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(key);
    if (raw != null && raw.isNotEmpty) {
      try {
        final list = jsonDecode(raw) as List<dynamic>;
        final restored = list.whereType<Map<String, dynamic>>().map((m) {
          return ChatMessage(
            id: (m['id'] as String?) ?? 'm',
            text: (m['text'] as String?) ?? '',
            isUser: (m['isUser'] as bool?) ?? false,
            timestamp: DateTime.tryParse((m['timestamp'] as String?) ?? '') ??
                DateTime.now(),
            animalKey: (m['animalKey'] as String?) ?? 'general',
            isError: (m['isError'] as bool?) ?? false,
            imageBase64: (m['imageBase64'] as String?) ?? '',
          );
        }).toList();
        if (mounted) {
          setState(() => _messages = restored);
          if (restored.isNotEmpty) _scrollToBottom();
          return;
        }
      } catch (_) {}
    }

    if (mounted) setState(() => _messages = []);
  }

  Future<void> _saveMessages() async {
    final key = _storageKey;
    if (key == null) return;
    final prefs = await SharedPreferences.getInstance();
    final encoded = jsonEncode(
      _messages
          .map((m) => {
                'id': m.id,
                'text': m.text,
                'isUser': m.isUser,
                'timestamp': m.timestamp.toIso8601String(),
                'animalKey': m.animalKey,
                'isError': m.isError,
                'imageBase64': m.imageBase64,
              })
          .toList(),
    );
    await prefs.setString(key, encoded);
  }

  Future<void> _clearHistory() async {
    SoundService.play(SoundEffect.delete);
    final key = _storageKey;
    if (key != null) {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(key);
    }
    if (!mounted) return;
    setState(() {
      _messages = [];
      _editingMessageId = null;
      _pendingImageBase64 = '';
      _pendingImageBytes = null;
    });
  }

  String _cleanPlainText(String input) {
    return input
        .replaceAll(RegExp(r'```[\s\S]*?```'), '')
        .replaceAll(RegExp(r'\*\*(.*?)\*\*'), r'$1')
        .replaceAll(RegExp(r'\*(.*?)\*'), r'$1')
        .replaceAll(RegExp(r'__(.*?)__'), r'$1')
        .replaceAll(RegExp(r'`([^`]*)`'), r'$1')
        .replaceAll(RegExp(r'^#{1,6}\s*', multiLine: true), '')
        .replaceAll(RegExp(r'^\s*[-*]\s+', multiLine: true), '• ')
        .trim();
  }

  @override
  void dispose() {
    _ambientCtrl.dispose();
    _inputController.dispose();
    _scrollController.dispose();
    _inputFocusNode.dispose();
    super.dispose();
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 280),
          curve: Curves.easeOut,
        );
      }
    });
  }

  Future<void> _pickAnimalPhoto(ImageSource source) async {
    if (widget.user == null) {
      SoundService.play(SoundEffect.warning);
      widget.onRequireAuth();
      return;
    }

    SoundService.play(SoundEffect.tap);
    try {
      final picker = ImagePicker();
      final file = await picker.pickImage(
        source: source,
        maxWidth: 720,
        maxHeight: 720,
        imageQuality: 72,
      );
      if (file == null) return;
      final bytes = await file.readAsBytes();
      if (!mounted) return;
      setState(() {
        _pendingImageBytes = bytes;
        _pendingImageBase64 = base64Encode(bytes);
      });
      _inputFocusNode.requestFocus();
    } catch (_) {
      SoundService.play(SoundEffect.error);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not open camera or gallery.')),
      );
    }
  }

  Future<void> _sendMessage(String rawText) async {
    final text = rawText.trim();
    final imageToSend = _pendingImageBase64;
    final hasImage = imageToSend.isNotEmpty;

    if ((text.isEmpty && !hasImage) || _isSending) return;

    if (widget.user == null) {
      SoundService.play(SoundEffect.warning);
      widget.onRequireAuth();
      return;
    }

    SoundService.play(SoundEffect.send);
    final editingId = _editingMessageId;
    final displayPrompt = text.isNotEmpty
        ? text
        : '📷 ${_tr(_selectedAnimal)} checkup';

    _inputController.clear();
    setState(() {
      if (editingId != null) {
        _messages.removeWhere((m) => m.id == editingId);
        _editingMessageId = null;
      }
      _messages.add(
        ChatMessage(
          id: 'u_${DateTime.now().millisecondsSinceEpoch}',
          text: displayPrompt,
          isUser: true,
          timestamp: DateTime.now(),
          animalKey: _selectedAnimal,
          imageBase64: imageToSend,
        ),
      );
      _pendingImageBase64 = '';
      _pendingImageBytes = null;
      _isSending = true;
    });
    _scrollToBottom();
    await _saveMessages();

    final lang = AppTranslations.getLanguage(widget.languageCode);

    try {
      final rawReply = await FarmAIService.askFarmAI(
        prompt: text,
        animalKey: _selectedAnimal,
        languageName: lang.name,
        languageCode: lang.code,
        imageBase64: hasImage ? imageToSend : null,
      );
      final cleanReply = _cleanPlainText(rawReply);
      SoundService.play(SoundEffect.receive);
      if (!mounted) return;
      setState(() {
        _messages.add(
          ChatMessage(
            id: 'a_${DateTime.now().millisecondsSinceEpoch}',
            text: cleanReply.isEmpty ? rawReply : cleanReply,
            isUser: false,
            timestamp: DateTime.now(),
            animalKey: _selectedAnimal,
          ),
        );
        _isSending = false;
      });
    } catch (e) {
      SoundService.play(SoundEffect.error);
      if (!mounted) return;
      setState(() {
        _messages.add(
          ChatMessage(
            id: 'e_${DateTime.now().millisecondsSinceEpoch}',
            text: '${_tr('ai_error_prefix')} $e',
            isUser: false,
            timestamp: DateTime.now(),
            isError: true,
          ),
        );
        _isSending = false;
      });
    }
    await _saveMessages();
    _scrollToBottom();
  }

  void _showMessageActions(ChatMessage msg) {
    SoundService.play(SoundEffect.tap);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        return Container(
          decoration: BoxDecoration(
            color: isDark ? const Color(0xFF15261C) : Colors.white,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(26)),
          ),
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 22),
          child: SafeArea(
            top: false,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 42,
                  height: 5,
                  decoration: BoxDecoration(
                    color: Colors.grey.shade400,
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                const SizedBox(height: 12),
                ListTile(
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                  leading: const Icon(
                    Icons.copy_rounded,
                    color: Color(0xFF0284C7),
                  ),
                  title: const Text(
                    'Copy',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                  onTap: () async {
                    Navigator.pop(ctx);
                    await Clipboard.setData(ClipboardData(text: msg.text));
                    SoundService.play(SoundEffect.tap);
                    if (!mounted) return;
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Copied to clipboard'),
                        duration: Duration(seconds: 1),
                      ),
                    );
                  },
                ),
                ListTile(
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                  leading: const Icon(
                    Icons.share_rounded,
                    color: Color(0xFF16A34A),
                  ),
                  title: const Text(
                    'Share',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                  onTap: () async {
                    Navigator.pop(ctx);
                    SoundService.play(SoundEffect.tap);
                    await SharePlus.instance.share(
                      ShareParams(text: msg.text),
                    );
                  },
                ),
                ListTile(
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                  leading: const Icon(
                    Icons.edit_rounded,
                    color: Color(0xFFD97706),
                  ),
                  title: Text(
                    msg.isUser ? 'Edit & Resend' : 'Reuse in Chat Box',
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  onTap: () {
                    Navigator.pop(ctx);
                    SoundService.play(SoundEffect.tap);
                    setState(() {
                      _editingMessageId = msg.isUser ? msg.id : null;
                      _inputController.text = msg.text;
                      _inputController.selection = TextSelection.fromPosition(
                        TextPosition(offset: msg.text.length),
                      );
                      if (msg.isUser && msg.imageBytes != null) {
                        _pendingImageBytes = msg.imageBytes;
                        _pendingImageBase64 = msg.imageBase64;
                      }
                    });
                    _inputFocusNode.requestFocus();
                  },
                ),
                ListTile(
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                  leading: const Icon(
                    Icons.delete_outline_rounded,
                    color: Color(0xFFDC2626),
                  ),
                  title: const Text(
                    'Delete',
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      color: Color(0xFFDC2626),
                    ),
                  ),
                  onTap: () async {
                    Navigator.pop(ctx);
                    SoundService.play(SoundEffect.delete);
                    setState(() {
                      _messages.removeWhere((m) => m.id == msg.id);
                      if (_editingMessageId == msg.id) {
                        _editingMessageId = null;
                      }
                    });
                    await _saveMessages();
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  void _showPhotoPreview(Uint8List bytes) {
    SoundService.play(SoundEffect.tap);
    showDialog<void>(
      context: context,
      builder: (ctx) => Dialog(
        backgroundColor: Colors.transparent,
        insetPadding: const EdgeInsets.all(16),
        child: Stack(
          alignment: Alignment.topRight,
          children: [
            InteractiveViewer(
              child: ClipRRect(
                borderRadius: BorderRadius.circular(20),
                child: Image.memory(
                  bytes,
                  fit: BoxFit.contain,
                  gaplessPlayback: true,
                ),
              ),
            ),
            IconButton.filled(
              onPressed: () => Navigator.pop(ctx),
              icon: const Icon(Icons.close_rounded),
              style: IconButton.styleFrom(
                backgroundColor: Colors.black.withValues(alpha: 0.65),
                foregroundColor: Colors.white,
              ),
            ),
          ],
        ),
      ),
    );
  }

  List<_IdeaCardData> _ideasForLanguage() {
    switch (widget.languageCode) {
      case 'ur':
        return const [
          _IdeaCardData(
            emoji: '🐣',
            title: '21 دن کی ہیچنگ',
            prompt: 'انڈوں کی ہیچنگ کے 18ویں دن کیا درجہ حرارت اور نمی ہونی چاہیے؟',
            animalKey: 'hen',
            gradient: [Color(0xFFFEF3C7), Color(0xFFFCD34D)],
          ),
          _IdeaCardData(
            emoji: '🐐',
            title: 'بکری کے بخار کا علاج',
            prompt: 'بکری کو بخار ہو تو فوری ابتدائی دیکھ بھال کیا کریں؟',
            animalKey: 'goat',
            gradient: [Color(0xFFF3E8FF), Color(0xFFD8B4FE)],
          ),
          _IdeaCardData(
            emoji: '🐄',
            title: 'دودھ بڑھانے کی خوراک',
            prompt: 'گائے اور بھینس کا دودھ بڑھانے کے لیے بہترین خوراک بتائیں۔',
            animalKey: 'cow',
            gradient: [Color(0xFFDCFCE7), Color(0xFF86EFAC)],
          ),
          _IdeaCardData(
            emoji: '📸',
            title: 'تصویر سے چیک اپ',
            prompt: 'جانور کی تصویر دیکھ کر بیماری جانچنے کے لیے کیا دکھانا چاہیے؟',
            animalKey: 'general',
            gradient: [Color(0xFFE0F2FE), Color(0xFF7DD3FC)],
          ),
        ];
      case 'ur_Latn':
        return const [
          _IdeaCardData(
            emoji: '🐣',
            title: '21-Din Hatching Tips',
            prompt: 'Din 18 lockdown par incubator ka temperature aur nami kitni rakhein?',
            animalKey: 'hen',
            gradient: [Color(0xFFFEF3C7), Color(0xFFFCD34D)],
          ),
          _IdeaCardData(
            emoji: '🐐',
            title: 'Bakri ka Bukhar',
            prompt: 'Bakri ko bukhar aur susti ho to fori ilaj aur ehtiyat batayein.',
            animalKey: 'goat',
            gradient: [Color(0xFFF3E8FF), Color(0xFFD8B4FE)],
          ),
          _IdeaCardData(
            emoji: '🐄',
            title: 'Doodh Barhane ki Feed',
            prompt: 'Gaye aur bhains ka doodh barhane ki asaan desi feed batayein.',
            animalKey: 'cow',
            gradient: [Color(0xFFDCFCE7), Color(0xFF86EFAC)],
          ),
          _IdeaCardData(
            emoji: '📸',
            title: 'Photo Checkup Guide',
            prompt: 'Kisi bimar murghi ya bakri ki photo kaise bhejein taake AI sahi checkup kare?',
            animalKey: 'general',
            gradient: [Color(0xFFE0F2FE), Color(0xFF7DD3FC)],
          ),
        ];
      case 'ar':
        return const [
          _IdeaCardData(
            emoji: '🐣',
            title: 'فقس البيض 21 يومًا',
            prompt: 'ما درجة الحرارة والرطوبة المناسبة في اليوم 18 لفقس البيض؟',
            animalKey: 'hen',
            gradient: [Color(0xFFFEF3C7), Color(0xFFFCD34D)],
          ),
          _IdeaCardData(
            emoji: '🐐',
            title: 'حمى الماعز',
            prompt: 'ما الإسعافات الأولية السريعة عند ارتفاع حرارة الماعز؟',
            animalKey: 'goat',
            gradient: [Color(0xFFF3E8FF), Color(0xFFD8B4FE)],
          ),
          _IdeaCardData(
            emoji: '🐄',
            title: 'زيادة إدرار الحليب',
            prompt: 'ما أفضل علف لزيادة إنتاج الحليب لدى الأبقار؟',
            animalKey: 'cow',
            gradient: [Color(0xFFDCFCE7), Color(0xFF86EFAC)],
          ),
          _IdeaCardData(
            emoji: '📸',
            title: 'فحص بالصورة',
            prompt: 'كيف أصوّر الحيوان المريض ليقوم الطبيب الذكي بفحصه بدقة؟',
            animalKey: 'general',
            gradient: [Color(0xFFE0F2FE), Color(0xFF7DD3FC)],
          ),
        ];
      case 'hi':
        return const [
          _IdeaCardData(
            emoji: '🐣',
            title: '21-दिन हैचिंग टिप्स',
            prompt: 'अंडे सेने के 18वें दिन तापमान और नमी कितनी रखनी चाहिए?',
            animalKey: 'hen',
            gradient: [Color(0xFFFEF3C7), Color(0xFFFCD34D)],
          ),
          _IdeaCardData(
            emoji: '🐐',
            title: 'बकरी बुखार प्राथमिक इलाज',
            prompt: 'बकरी को बुखार और सुस्ती होने पर तुरंत क्या करें?',
            animalKey: 'goat',
            gradient: [Color(0xFFF3E8FF), Color(0xFFD8B4FE)],
          ),
          _IdeaCardData(
            emoji: '🐄',
            title: 'दूध बढ़ाने का चारा',
            prompt: 'गाय और भैंस का दूध बढ़ाने के लिए संतुलित आहार बताएं।',
            animalKey: 'cow',
            gradient: [Color(0xFFDCFCE7), Color(0xFF86EFAC)],
          ),
          _IdeaCardData(
            emoji: '📸',
            title: 'फोटो से जांच',
            prompt: 'बीमार पशु की फोटो AI को कैसे भेजें ताकि सही जांच मिले?',
            animalKey: 'general',
            gradient: [Color(0xFFE0F2FE), Color(0xFF7DD3FC)],
          ),
        ];
      case 'es':
        return const [
          _IdeaCardData(
            emoji: '🐣',
            title: 'Incubación Día 18',
            prompt: '¿Qué temperatura y humedad necesito en el día 18 de incubación?',
            animalKey: 'hen',
            gradient: [Color(0xFFFEF3C7), Color(0xFFFCD34D)],
          ),
          _IdeaCardData(
            emoji: '🐐',
            title: 'Fiebre en Cabras',
            prompt: '¿Qué primeros auxilios aplicar si una cabra tiene fiebre?',
            animalKey: 'goat',
            gradient: [Color(0xFFF3E8FF), Color(0xFFD8B4FE)],
          ),
          _IdeaCardData(
            emoji: '🐄',
            title: 'Más Leche Lechera',
            prompt: '¿Qué alimentación ayuda a aumentar la leche en vacas?',
            animalKey: 'cow',
            gradient: [Color(0xFFDCFCE7), Color(0xFF86EFAC)],
          ),
          _IdeaCardData(
            emoji: '📸',
            title: 'Revisión con Foto',
            prompt: '¿Cómo tomar una buena foto para revisar la salud de mi animal?',
            animalKey: 'general',
            gradient: [Color(0xFFE0F2FE), Color(0xFF7DD3FC)],
          ),
        ];
      default:
        return const [
          _IdeaCardData(
            emoji: '🐣',
            title: 'Day 18 Lockdown',
            prompt: 'What temperature and humidity should I set for Day 18 egg lockdown?',
            animalKey: 'hen',
            gradient: [Color(0xFFFEF3C7), Color(0xFFFCD34D)],
          ),
          _IdeaCardData(
            emoji: '🐐',
            title: 'Goat Fever First Aid',
            prompt: 'My goat has fever and low appetite. What quick first aid should I give?',
            animalKey: 'goat',
            gradient: [Color(0xFFF3E8FF), Color(0xFFD8B4FE)],
          ),
          _IdeaCardData(
            emoji: '🐄',
            title: 'Boost Milk Yield',
            prompt: 'What balanced daily feed boosts milk yield in dairy cows and buffaloes?',
            animalKey: 'cow',
            gradient: [Color(0xFFDCFCE7), Color(0xFF86EFAC)],
          ),
          _IdeaCardData(
            emoji: '📸',
            title: 'Photo Health Check',
            prompt: 'How should I capture a photo of my chicken or goat for an accurate AI checkup?',
            animalKey: 'general',
            gradient: [Color(0xFFE0F2FE), Color(0xFF7DD3FC)],
          ),
        ];
    }
  }

  Widget _buildEmptyHeroWithIdeas(bool isDark) {
    final ideas = _ideasForLanguage();
    final lang = AppTranslations.getLanguage(widget.languageCode);

    return AnimatedBuilder(
      animation: _ambientCtrl,
      builder: (context, _) {
        final t = Curves.easeInOut.transform(_ambientCtrl.value);
        final floatY = math.sin(t * math.pi) * -6.0;

        return SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 18, 16, 12),
          child: Column(
            children: [
              // Next-Gen Glowing AI Vet Orb
              Transform.translate(
                offset: Offset(0, floatY),
                child: Container(
                  width: 82,
                  height: 82,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: const LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [Color(0xFF4ADE80), Color(0xFF0F766E)],
                    ),
                    border: Border.all(
                      color: const Color(0xFFFEF08A),
                      width: 2.5,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: const Color(0xFF22C55E)
                            .withValues(alpha: 0.25 + t * 0.2),
                        blurRadius: 20 + t * 10,
                        spreadRadius: 3,
                      ),
                    ],
                  ),
                  child: const Center(
                    child: Icon(
                      Icons.auto_awesome_rounded,
                      color: Colors.white,
                      size: 38,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Text(
                _tr('ai_title'),
                style: const TextStyle(
                  fontSize: 21,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: 5),
              Text(
                '${lang.flag} ${lang.nativeName} • Photo & Smart Vet Checkup',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 12.5,
                  color: isDark ? Colors.grey.shade300 : Colors.grey.shade700,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 20),

              // 4 Animated Smart Idea Cards
              GridView.builder(
                padding: EdgeInsets.zero,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: ideas.length,
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2,
                  crossAxisSpacing: 11,
                  mainAxisSpacing: 11,
                  childAspectRatio: 1.24,
                ),
                itemBuilder: (context, index) {
                  final idea = ideas[index];
                  final wave = math.sin((t + index * 0.25) * math.pi) * -3.0;
                  return Transform.translate(
                    offset: Offset(0, wave),
                    child: GestureDetector(
                      onTap: () {
                        SoundService.play(SoundEffect.tap);
                        setState(() => _selectedAnimal = idea.animalKey);
                        _sendMessage(idea.prompt);
                      },
                      child: Container(
                        padding: const EdgeInsets.all(13),
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: idea.gradient,
                          ),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: Colors.white.withValues(alpha: 0.9),
                            width: 2,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: idea.gradient.last.withValues(alpha: 0.4),
                              blurRadius: 8,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              idea.emoji,
                              style: const TextStyle(fontSize: 28),
                            ),
                            Text(
                              idea.title,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 13.5,
                                fontWeight: FontWeight.w900,
                                color: Color(0xFF0F172A),
                                height: 1.15,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: isDark
              ? const [Color(0xFF0C1D13), Color(0xFF0F2619)]
              : const [Color(0xFFF0FDF4), Color(0xFFE6F4EC)],
        ),
      ),
      child: Column(
        children: [
          // Clean Compact Animal Selector Strip + Clear Chat button (No "Cloud Ready" clutter!)
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 8, 8, 4),
            child: Row(
              children: [
                Expanded(
                  child: SizedBox(
                    height: 38,
                    child: ListView(
                      scrollDirection: Axis.horizontal,
                      children: [
                        Padding(
                          padding: const EdgeInsetsDirectional.only(end: 7),
                          child: ChoiceChip(
                            label: Text('✨ ${_tr('general')}'),
                            visualDensity: VisualDensity.compact,
                            selected: _selectedAnimal == 'general',
                            onSelected: (_) {
                              SoundService.play(SoundEffect.tap);
                              setState(() => _selectedAnimal = 'general');
                            },
                          ),
                        ),
                        ...kHalalLivestock.map(
                          (animal) => Padding(
                            padding: const EdgeInsetsDirectional.only(end: 7),
                            child: ChoiceChip(
                              label: Text('${animal.emoji} ${_tr(animal.key)}'),
                              visualDensity: VisualDensity.compact,
                              selected: _selectedAnimal == animal.key,
                              onSelected: (_) {
                                SoundService.play(SoundEffect.tap);
                                setState(() => _selectedAnimal = animal.key);
                              },
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                if (widget.user != null && _messages.isNotEmpty)
                  IconButton(
                    onPressed: _clearHistory,
                    icon: const Icon(Icons.delete_sweep_rounded, size: 22),
                    tooltip: 'Clear chat',
                  ),
              ],
            ),
          ),

          // Main Chat Area (Animated Ideas when empty, Messages when active!)
          Expanded(
            child: _messages.isEmpty && !_isSending
                ? _buildEmptyHeroWithIdeas(isDark)
                : ListView.builder(
                    controller: _scrollController,
                    padding: const EdgeInsets.fromLTRB(14, 8, 14, 12),
                    itemCount: _messages.length + (_isSending ? 1 : 0),
                    itemBuilder: (context, index) {
                      if (_isSending && index == _messages.length) {
                        return Align(
                          alignment: AlignmentDirectional.centerStart,
                          child: Container(
                            margin: const EdgeInsets.symmetric(vertical: 6),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 12,
                            ),
                            decoration: BoxDecoration(
                              color: isDark
                                  ? const Color(0xFF172D20)
                                  : Colors.white,
                              borderRadius: BorderRadius.circular(18),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const SizedBox(
                                  width: 15,
                                  height: 15,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Text(
                                  _tr('ai_thinking'),
                                  style: const TextStyle(fontSize: 13),
                                ),
                              ],
                            ),
                          ),
                        );
                      }

                      final msg = _messages[index];
                      final bgColor = msg.isUser
                          ? const Color(0xFF15803D)
                          : (msg.isError
                              ? const Color(0xFFFEF2F2)
                              : (isDark
                                  ? const Color(0xFF172D20)
                                  : Colors.white));
                      final textColor = msg.isUser
                          ? Colors.white
                          : (msg.isError
                              ? const Color(0xFF991B1B)
                              : (isDark
                                  ? Colors.white
                                  : const Color(0xFF0F172A)));

                      return Align(
                        alignment: msg.isUser
                            ? AlignmentDirectional.centerEnd
                            : AlignmentDirectional.centerStart,
                        child: GestureDetector(
                          onLongPress: () => _showMessageActions(msg),
                          child: Container(
                            constraints: BoxConstraints(
                              maxWidth:
                                  MediaQuery.of(context).size.width * 0.82,
                            ),
                            margin: const EdgeInsets.symmetric(vertical: 5),
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: bgColor,
                              borderRadius: BorderRadiusDirectional.only(
                                topStart: const Radius.circular(20),
                                topEnd: const Radius.circular(20),
                                bottomStart:
                                    Radius.circular(msg.isUser ? 20 : 5),
                                bottomEnd:
                                    Radius.circular(msg.isUser ? 5 : 20),
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withValues(alpha: 0.05),
                                  blurRadius: 6,
                                  offset: const Offset(0, 2),
                                ),
                              ],
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                if (msg.imageBytes != null) ...[
                                  GestureDetector(
                                    onTap: () =>
                                        _showPhotoPreview(msg.imageBytes!),
                                    child: ClipRRect(
                                      borderRadius: BorderRadius.circular(14),
                                      child: Image.memory(
                                        msg.imageBytes!,
                                        width: 210,
                                        height: 170,
                                        fit: BoxFit.cover,
                                        gaplessPlayback: true,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                ],
                                Padding(
                                  padding:
                                      const EdgeInsets.symmetric(horizontal: 4),
                                  child: Text(
                                    msg.text,
                                    style: TextStyle(
                                      color: textColor,
                                      fontSize: 14.5,
                                      height: 1.45,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      );
                    },
                  ),
          ),

          // Active Editing Pill OR Pending Photo Preview Strip
          if (_editingMessageId != null)
            Container(
              width: double.infinity,
              margin: const EdgeInsets.fromLTRB(12, 0, 12, 6),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: const Color(0xFFFEF3C7),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.edit_rounded,
                    size: 16,
                    color: Color(0xFFB45309),
                  ),
                  const SizedBox(width: 6),
                  const Expanded(
                    child: Text(
                      'Editing message...',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFF78350F),
                      ),
                    ),
                  ),
                  GestureDetector(
                    onTap: () {
                      setState(() {
                        _editingMessageId = null;
                        _inputController.clear();
                      });
                    },
                    child: const Icon(
                      Icons.close_rounded,
                      size: 18,
                      color: Color(0xFF78350F),
                    ),
                  ),
                ],
              ),
            ),

          if (_pendingImageBytes != null)
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(14, 0, 14, 8),
                child: Stack(
                  clipBehavior: Clip.none,
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(16),
                      child: Image.memory(
                        _pendingImageBytes!,
                        width: 82,
                        height: 82,
                        fit: BoxFit.cover,
                        gaplessPlayback: true,
                      ),
                    ),
                    Positioned(
                      top: -6,
                      right: -6,
                      child: GestureDetector(
                        onTap: () {
                          SoundService.play(SoundEffect.tap);
                          setState(() {
                            _pendingImageBytes = null;
                            _pendingImageBase64 = '';
                          });
                        },
                        child: Container(
                          padding: const EdgeInsets.all(4),
                          decoration: const BoxDecoration(
                            color: Color(0xFFDC2626),
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.close_rounded,
                            size: 14,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),

          // Next-Gen Auto-Expanding Stylish Composer (Camera + Gallery + Copy/Cut/Paste + Send)
          SafeArea(
            top: false,
            child: Container(
              margin: const EdgeInsets.fromLTRB(10, 4, 10, 10),
              padding: const EdgeInsets.fromLTRB(6, 6, 6, 6),
              decoration: BoxDecoration(
                color: isDark ? const Color(0xFF172D20) : Colors.white,
                borderRadius: BorderRadius.circular(28),
                border: Border.all(
                  color: const Color(0xFF22C55E).withValues(alpha: 0.45),
                  width: 1.6,
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.08),
                    blurRadius: 12,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  IconButton(
                    onPressed: _isSending
                        ? null
                        : () => _pickAnimalPhoto(ImageSource.camera),
                    icon: const Icon(Icons.photo_camera_rounded),
                    color: const Color(0xFF16A34A),
                    tooltip: 'Camera Checkup',
                  ),
                  IconButton(
                    onPressed: _isSending
                        ? null
                        : () => _pickAnimalPhoto(ImageSource.gallery),
                    icon: const Icon(Icons.photo_library_rounded),
                    color: const Color(0xFF0284C7),
                    tooltip: 'Gallery Photo',
                  ),
                  Expanded(
                    child: TextField(
                      controller: _inputController,
                      focusNode: _inputFocusNode,
                      enableInteractiveSelection: true,
                      minLines: 1,
                      maxLines: 5,
                      keyboardType: TextInputType.multiline,
                      textCapitalization: TextCapitalization.sentences,
                      decoration: InputDecoration(
                        hintText: _tr('ai_placeholder'),
                        border: InputBorder.none,
                        isDense: true,
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 11,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 4),
                  GestureDetector(
                    onTap: _isSending
                        ? null
                        : () => _sendMessage(_inputController.text),
                    child: Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: const LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [Color(0xFF4ADE80), Color(0xFF15803D)],
                        ),
                        boxShadow: [
                          BoxShadow(
                            color:
                                const Color(0xFF15803D).withValues(alpha: 0.35),
                            blurRadius: 8,
                            offset: const Offset(0, 3),
                          ),
                        ],
                      ),
                      child: Icon(
                        _editingMessageId != null
                            ? Icons.check_rounded
                            : Icons.send_rounded,
                        color: Colors.white,
                        size: 20,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
