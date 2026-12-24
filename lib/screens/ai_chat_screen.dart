import 'package:flutter/material.dart';

import '../l10n/app_translations.dart';
import '../models/livestock_models.dart';
import '../services/farm_ai_service.dart';

class AIChatScreen extends StatefulWidget {
  final String languageCode;
  final String pendingAnimalKey;
  final String? pendingPrompt;
  final int triggerTicket;

  const AIChatScreen({
    super.key,
    required this.languageCode,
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

  final List<ChatMessage> _messages = [];
  String _selectedAnimal = 'general';
  bool _isSending = false;

  String _tr(String key) => AppTranslations.t(widget.languageCode, key);

  @override
  void initState() {
    super.initState();
    _selectedAnimal = widget.pendingAnimalKey;
    _seedWelcomeMessage();
    if (widget.pendingPrompt != null && widget.pendingPrompt!.trim().isNotEmpty) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _sendMessage(widget.pendingPrompt!.trim());
      });
    }
  }

  @override
  void didUpdateWidget(covariant AIChatScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.languageCode != widget.languageCode &&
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

  void _seedWelcomeMessage() {
    _messages.add(
      ChatMessage(
        id: 'welcome',
        text: _tr('ai_welcome'),
        isUser: false,
        timestamp: DateTime.now(),
      ),
    );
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

    final lang = AppTranslations.getLanguage(widget.languageCode);

    try {
      final reply = await FarmAIService.askFarmAI(
        prompt: text,
        animalKey: _selectedAnimal,
        languageName: lang.name,
        languageCode: lang.code,
      );
      if (!mounted) return;
      setState(() {
        _messages.add(
          ChatMessage(
            id: 'a_${DateTime.now().millisecondsSinceEpoch}',
            text: reply,
            isUser: false,
            timestamp: DateTime.now(),
            animalKey: _selectedAnimal,
          ),
        );
        _isSending = false;
      });
    } catch (e) {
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
    _scrollToBottom();
  }

  @override
  Widget build(BuildContext context) {
    final quickQuestions = [
      _tr('quick_q1'),
      _tr('quick_q2'),
      _tr('quick_q3'),
      _tr('quick_q4'),
    ];

    return Column(
      children: [
        // Header Status Banner
        Container(
          width: double.infinity,
          margin: const EdgeInsets.fromLTRB(16, 10, 16, 6),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            color: const Color(0xFF0F766E).withValues(alpha: 0.08),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: const Color(0xFF0F766E).withValues(alpha: 0.16),
            ),
          ),
          child: Row(
            children: [
              const Icon(
                Icons.auto_awesome_rounded,
                color: Color(0xFF0F766E),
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
                      _tr('ai_subtitle'),
                      style: TextStyle(
                        fontSize: 11.5,
                        color: Colors.grey.shade700,
                      ),
                    ),
                  ],
                ),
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

        // 100% Halal Animal Context Selector Chips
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
                  onSelected: (_) =>
                      setState(() => _selectedAnimal = 'general'),
                ),
              ),
              ...kHalalLivestock.map(
                (animal) => Padding(
                  padding: const EdgeInsetsDirectional.only(end: 8),
                  child: ChoiceChip(
                    label: Text('${animal.emoji} ${_tr(animal.key)}'),
                    selected: _selectedAnimal == animal.key,
                    onSelected: (_) =>
                        setState(() => _selectedAnimal = animal.key),
                  ),
                ),
              ),
            ],
          ),
        ),

        // Messages List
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
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: Colors.grey.shade200),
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
                  ? const Color(0xFF0F766E)
                  : (msg.isError ? const Color(0xFFFEF2F2) : Colors.white);
              final textColor = msg.isUser
                  ? Colors.white
                  : (msg.isError
                      ? const Color(0xFF991B1B)
                      : const Color(0xFF1E293B));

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
                                : Colors.grey.shade200,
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

        // Quick Question Prompts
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
                label: Text(
                  q,
                  style: const TextStyle(fontSize: 12),
                ),
                onPressed: () => _sendMessage(q),
              );
            },
          ),
        ),
        const SizedBox(height: 6),

        // Message Composer
        SafeArea(
          top: false,
          child: Container(
            padding: const EdgeInsets.fromLTRB(12, 8, 12, 10),
            decoration: BoxDecoration(
              color: Colors.white,
              border: Border(top: BorderSide(color: Colors.grey.shade200)),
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
                      fillColor: const Color(0xFFF1F5F9),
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
                    backgroundColor: const Color(0xFF0F766E),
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
