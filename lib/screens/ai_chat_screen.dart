import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../l10n/app_translations.dart';
import '../models/livestock_models.dart';
import '../models/user_model.dart';
import '../services/farm_ai_service.dart';
import '../services/sound_service.dart';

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

class _AIChatScreenState extends State<AIChatScreen> {
  final TextEditingController _inputController = TextEditingController();
  final ScrollController _scrollController = ScrollController();

  List<ChatMessage> _messages = [];
  String _selectedAnimal = 'general';
  bool _isSending = false;

  String _tr(String key) => AppTranslations.t(widget.languageCode, key);

  String? get _storageKey => widget.user != null
      ? 'farmai_chat_${widget.user!.objectId}'
      : null;

  @override
  void initState() {
    super.initState();
    _selectedAnimal = widget.pendingAnimalKey;
    _loadMessages();
  }

  @override
  void didUpdateWidget(covariant AIChatScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.user?.objectId != widget.user?.objectId) {
      _loadMessages();
    } else if (oldWidget.languageCode != widget.languageCode &&
        _messages.length == 1 &&
        !_messages.first.isUser) {
      setState(() {
        _messages[0] = ChatMessage(
          id: 'welcome',
          text: _tr('ai_welcome'),
          isUser: false,
          timestamp: DateTime.now(),
        );
      });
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
      setState(() {
        _messages = [_welcomeMessage()];
      });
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
          );
        }).toList();
        if (restored.isNotEmpty && mounted) {
          setState(() => _messages = restored);
          _scrollToBottom();
          return;
        }
      } catch (_) {}
    }

    if (mounted) {
      setState(() => _messages = [_welcomeMessage()]);
    }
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
    setState(() => _messages = [_welcomeMessage()]);
  }

  ChatMessage _welcomeMessage() => ChatMessage(
        id: 'welcome',
        text: _tr('ai_welcome'),
        isUser: false,
        timestamp: DateTime.now(),
      );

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
    _inputController.dispose();
    _scrollController.dispose();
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

  Future<void> _sendMessage(String rawText) async {
    final text = rawText.trim();
    if (text.isEmpty || _isSending) return;

    if (widget.user == null) {
      SoundService.play(SoundEffect.warning);
      widget.onRequireAuth();
      return;
    }

    SoundService.play(SoundEffect.send);
    _inputController.clear();
    setState(() {
      _messages.add(
        ChatMessage(
          id: 'u_${DateTime.now().millisecondsSinceEpoch}',
          text: text,
          isUser: true,
          timestamp: DateTime.now(),
          animalKey: _selectedAnimal,
        ),
      );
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

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final quickQuestions = [
      _tr('quick_q1'),
      _tr('quick_q2'),
      _tr('quick_q3'),
      _tr('quick_q4'),
    ];

    return Column(
      children: [
        Container(
          width: double.infinity,
          margin: const EdgeInsets.fromLTRB(16, 10, 16, 6),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
          decoration: BoxDecoration(
            color:
                const Color(0xFF15803D).withValues(alpha: isDark ? 0.22 : 0.10),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: const Color(0xFF22C55E).withValues(alpha: 0.28),
            ),
          ),
          child: Row(
            children: [
              const Icon(
                Icons.auto_awesome_rounded,
                color: Color(0xFF16A34A),
                size: 20,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _tr('ai_title'),
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 13.5,
                      ),
                    ),
                    Text(
                      widget.user != null
                          ? 'Saved to ${widget.user!.name}\'s history'
                          : 'Sign up to save your AI chat history',
                      style: const TextStyle(fontSize: 11),
                    ),
                  ],
                ),
              ),
              if (widget.user != null && _messages.length > 1)
                IconButton(
                  onPressed: _clearHistory,
                  icon: const Icon(Icons.delete_sweep_rounded, size: 20),
                  tooltip: 'Clear chat',
                ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: FarmAIService.isConfigured
                      ? const Color(0xFFDCFCE7)
                      : const Color(0xFFFEF3C7),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  FarmAIService.isConfigured ? 'Cloud Ready' : 'Demo',
                  style: TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w800,
                    color: FarmAIService.isConfigured
                        ? const Color(0xFF15803D)
                        : const Color(0xFFB45309),
                  ),
                ),
              ),
            ],
          ),
        ),
        SizedBox(
          height: 44,
          child: ListView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
            children: [
              Padding(
                padding: const EdgeInsetsDirectional.only(end: 8),
                child: ChoiceChip(
                  label: Text('✨ ${_tr('general')}'),
                  selected: _selectedAnimal == 'general',
                  onSelected: (_) {
                    SoundService.play(SoundEffect.tap);
                    setState(() => _selectedAnimal = 'general');
                  },
                ),
              ),
              ...kHalalLivestock.map(
                (animal) => Padding(
                  padding: const EdgeInsetsDirectional.only(end: 8),
                  child: ChoiceChip(
                    label: Text('${animal.emoji} ${_tr(animal.key)}'),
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
        Expanded(
          child: ListView.builder(
            controller: _scrollController,
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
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
                      color: isDark ? const Color(0xFF16271D) : Colors.white,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const SizedBox(
                          width: 15,
                          height: 15,
                          child: CircularProgressIndicator(strokeWidth: 2),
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
                      : (isDark ? const Color(0xFF16271D) : Colors.white));
              final textColor = msg.isUser
                  ? Colors.white
                  : (msg.isError
                      ? const Color(0xFF991B1B)
                      : (isDark ? Colors.white : const Color(0xFF1E293B)));

              return Align(
                alignment: msg.isUser
                    ? AlignmentDirectional.centerEnd
                    : AlignmentDirectional.centerStart,
                child: Container(
                  constraints: BoxConstraints(
                    maxWidth: MediaQuery.of(context).size.width * 0.80,
                  ),
                  margin: const EdgeInsets.symmetric(vertical: 5),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 11,
                  ),
                  decoration: BoxDecoration(
                    color: bgColor,
                    borderRadius: BorderRadiusDirectional.only(
                      topStart: const Radius.circular(18),
                      topEnd: const Radius.circular(18),
                      bottomStart: Radius.circular(msg.isUser ? 18 : 4),
                      bottomEnd: Radius.circular(msg.isUser ? 4 : 18),
                    ),
                    border: msg.isUser
                        ? null
                        : Border.all(
                            color: msg.isError
                                ? const Color(0xFFFECACA)
                                : Colors.grey.withValues(alpha: 0.2),
                          ),
                  ),
                  child: SelectableText(
                    msg.text,
                    style: TextStyle(
                      color: textColor,
                      fontSize: 14,
                      height: 1.45,
                    ),
                  ),
                ),
              );
            },
          ),
        ),
        SizedBox(
          height: 40,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            itemCount: quickQuestions.length,
            separatorBuilder: (_, __) => const SizedBox(width: 8),
            itemBuilder: (context, index) {
              final q = quickQuestions[index];
              return ActionChip(
                label: Text(q, style: const TextStyle(fontSize: 12)),
                onPressed: () => _sendMessage(q),
              );
            },
          ),
        ),
        const SizedBox(height: 6),
        SafeArea(
          top: false,
          child: Container(
            padding: const EdgeInsets.fromLTRB(12, 8, 12, 10),
            decoration: BoxDecoration(
              color: isDark ? const Color(0xFF132219) : Colors.white,
              border: Border(
                top: BorderSide(color: Colors.grey.withValues(alpha: 0.2)),
              ),
            ),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _inputController,
                    textInputAction: TextInputAction.send,
                    onSubmitted: _sendMessage,
                    decoration: InputDecoration(
                      hintText: _tr('ai_placeholder'),
                      filled: true,
                      fillColor: isDark
                          ? const Color(0xFF1E3327)
                          : const Color(0xFFF1F5F9),
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 12,
                      ),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(24),
                        borderSide: BorderSide.none,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                IconButton.filled(
                  onPressed: _isSending
                      ? null
                      : () => _sendMessage(_inputController.text),
                  style: IconButton.styleFrom(
                    backgroundColor: const Color(0xFF15803D),
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.all(13),
                  ),
                  icon: const Icon(Icons.send_rounded, size: 20),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
