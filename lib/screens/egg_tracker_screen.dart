import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../l10n/app_translations.dart';
import '../models/livestock_models.dart';
import '../widgets/animal_illustration.dart';

class EggTrackerScreen extends StatefulWidget {
  final String languageCode;
  final void Function(String animalKey, String? starterPrompt) onAskAI;

  const EggTrackerScreen({
    super.key,
    required this.languageCode,
    required this.onAskAI,
  });

  @override
  State<EggTrackerScreen> createState() => _EggTrackerScreenState();
}

class _EggTrackerScreenState extends State<EggTrackerScreen> {
  static const String _storageKey = 'farmai_egg_batches_v1';

  List<EggHatchBatch> _batches = [];
  bool _loading = true;

  String _tr(String key) => AppTranslations.t(widget.languageCode, key);

  @override
  void initState() {
    super.initState();
    _loadBatches();
  }

  Future<void> _loadBatches() async {
    final prefs = await SharedPreferences.getInstance();
    if (!prefs.containsKey(_storageKey)) {
      // Seed one sample batch so first-time users immediately see the live tracker.
      final sample = EggHatchBatch(
        id: 'demo_hen_batch',
        name: 'Desi Hen Batch #1',
        species: EggSpecies.chicken,
        eggCount: 12,
        startDate: DateTime.now().subtract(const Duration(days: 14)),
        notes: 'Turn eggs 5 times daily until Day 18 lockdown.',
      );
      _batches = [sample];
      await _saveBatches();
    } else {
      final raw = prefs.getString(_storageKey);
      if (raw != null && raw.isNotEmpty) {
        try {
          final list = jsonDecode(raw) as List<dynamic>;
          _batches = list
              .whereType<Map<String, dynamic>>()
              .map(EggHatchBatch.fromJson)
              .toList();
        } catch (_) {
          _batches = [];
        }
      }
    }
    if (mounted) {
      setState(() => _loading = false);
    }
  }

  Future<void> _saveBatches() async {
    final prefs = await SharedPreferences.getInstance();
    final encoded = jsonEncode(_batches.map((b) => b.toJson()).toList());
    await prefs.setString(_storageKey, encoded);
  }

  Color _stageColor(HatchStage stage) {
    switch (stage) {
      case HatchStage.incubation:
        return const Color(0xFF0F766E);
      case HatchStage.candling:
        return const Color(0xFF0284C7);
      case HatchStage.lockdown:
        return const Color(0xFFD97706);
      case HatchStage.hatchDay:
        return const Color(0xFF15803D);
      case HatchStage.completed:
        return const Color(0xFF475569);
    }
  }

  String _stageLabel(HatchStage stage) => _tr('stage_${stage.name}');

  Future<void> _openAddBatchSheet() async {
    final nameController = TextEditingController();
    final countController = TextEditingController(text: '12');
    final notesController = TextEditingController();
    EggSpecies selectedSpecies = EggSpecies.chicken;
    DateTime selectedDate = DateTime.now();

    final created = await showModalBottomSheet<EggHatchBatch>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setModalState) {
            return Padding(
              padding: EdgeInsets.only(
                bottom: MediaQuery.of(ctx).viewInsets.bottom,
              ),
              child: Container(
                decoration: const BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
                ),
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
                child: SafeArea(
                  top: false,
                  child: SingleChildScrollView(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Center(
                          child: Container(
                            width: 44,
                            height: 5,
                            decoration: BoxDecoration(
                              color: Colors.grey.shade300,
                              borderRadius: BorderRadius.circular(10),
                            ),
                          ),
                        ),
                        const SizedBox(height: 16),
                        Text(
                          _tr('add_batch'),
                          style: const TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 16),
                        TextField(
                          controller: nameController,
                          decoration: InputDecoration(
                            labelText: _tr('batch_name'),
                            hintText: _tr('batch_name_hint'),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                        ),
                        const SizedBox(height: 14),
                        Text(
                          _tr('species'),
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 8),
                        SegmentedButton<EggSpecies>(
                          segments: [
                            ButtonSegment(
                              value: EggSpecies.chicken,
                              icon: const Text('🐔'),
                              label: Text(_tr('chicken_21')),
                            ),
                            ButtonSegment(
                              value: EggSpecies.duck,
                              icon: const Text('🦆'),
                              label: Text(_tr('duck_28')),
                            ),
                          ],
                          selected: {selectedSpecies},
                          onSelectionChanged: (set) {
                            setModalState(() => selectedSpecies = set.first);
                          },
                        ),
                        const SizedBox(height: 14),
                        Row(
                          children: [
                            Expanded(
                              child: TextField(
                                controller: countController,
                                keyboardType: TextInputType.number,
                                decoration: InputDecoration(
                                  labelText: _tr('egg_count'),
                                  border: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(14),
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: OutlinedButton.icon(
                                onPressed: () async {
                                  final picked = await showDatePicker(
                                    context: ctx,
                                    initialDate: selectedDate,
                                    firstDate: DateTime.now()
                                        .subtract(const Duration(days: 35)),
                                    lastDate: DateTime.now(),
                                  );
                                  if (picked != null) {
                                    setModalState(() => selectedDate = picked);
                                  }
                                },
                                icon: const Icon(Icons.calendar_today_rounded,
                                    size: 16),
                                label: Text(
                                  DateFormat('dd MMM').format(selectedDate),
                                ),
                                style: OutlinedButton.styleFrom(
                                  padding:
                                      const EdgeInsets.symmetric(vertical: 16),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(14),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 14),
                        TextField(
                          controller: notesController,
                          maxLines: 2,
                          decoration: InputDecoration(
                            labelText: _tr('notes_optional'),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                        ),
                        const SizedBox(height: 18),
                        Row(
                          children: [
                            Expanded(
                              child: OutlinedButton(
                                onPressed: () => Navigator.pop(ctx),
                                style: OutlinedButton.styleFrom(
                                  padding:
                                      const EdgeInsets.symmetric(vertical: 14),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(14),
                                  ),
                                ),
                                child: Text(_tr('cancel')),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: FilledButton(
                                onPressed: () {
                                  final parsedCount =
                                      int.tryParse(countController.text.trim());
                                  final count = (parsedCount != null &&
                                          parsedCount > 0)
                                      ? parsedCount
                                      : 12;
                                  final title =
                                      nameController.text.trim().isEmpty
                                          ? (selectedSpecies ==
                                                  EggSpecies.chicken
                                              ? 'Chicken Batch'
                                              : 'Duck Batch')
                                          : nameController.text.trim();
                                  Navigator.pop(
                                    ctx,
                                    EggHatchBatch(
                                      id: DateTime.now()
                                          .millisecondsSinceEpoch
                                          .toString(),
                                      name: title,
                                      species: selectedSpecies,
                                      eggCount: count,
                                      startDate: selectedDate,
                                      notes: notesController.text.trim(),
                                    ),
                                  );
                                },
                                style: FilledButton.styleFrom(
                                  backgroundColor: const Color(0xFFD97706),
                                  padding:
                                      const EdgeInsets.symmetric(vertical: 14),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(14),
                                  ),
                                ),
                                child: Text(_tr('save')),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            );
          },
        );
      },
    );

    nameController.dispose();
    countController.dispose();
    notesController.dispose();

    if (created != null && mounted) {
      setState(() => _batches.insert(0, created));
      await _saveBatches();
    }
  }

  Future<void> _deleteBatch(EggHatchBatch batch) async {
    setState(() => _batches.removeWhere((b) => b.id == batch.id));
    await _saveBatches();
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Center(child: CircularProgressIndicator());
    }

    return Scaffold(
      backgroundColor: Colors.transparent,
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _openAddBatchSheet,
        backgroundColor: const Color(0xFFD97706),
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add_rounded),
        label: Text(_tr('add_batch')),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 92),
        children: [
          Text(
            _tr('egg_tracker_title'),
            style: const TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 12),
          if (_batches.isEmpty)
            Container(
              padding: const EdgeInsets.all(28),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(22),
              ),
              child: Column(
                children: [
                  const Text('🥚', style: TextStyle(fontSize: 48)),
                  const SizedBox(height: 12),
                  Text(
                    _tr('no_batches'),
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 14,
                      height: 1.5,
                      color: Colors.grey.shade700,
                    ),
                  ),
                ],
              ),
            )
          else
            ..._batches.map((batch) {
              final accent = _stageColor(batch.stage);
              final hatchStr =
                  DateFormat('dd MMM yyyy').format(batch.expectedHatchDate);
              final animalKey =
                  batch.species == EggSpecies.chicken ? 'hen' : 'duck';

              return Container(
                margin: const EdgeInsets.only(bottom: 14),
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(22),
                  border: Border.all(color: accent.withValues(alpha: 0.22)),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.03),
                      blurRadius: 12,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        AnimatedEggIncubator(
                          progress: batch.progress,
                          currentDay: batch.clampedDay,
                          totalDays: batch.totalDays,
                          stage: batch.stage,
                          accentColor: accent,
                          size: 92,
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      batch.name,
                                      style: const TextStyle(
                                        fontSize: 16,
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                  ),
                                  IconButton(
                                    onPressed: () => _deleteBatch(batch),
                                    icon: Icon(
                                      Icons.delete_outline_rounded,
                                      color: Colors.grey.shade500,
                                      size: 20,
                                    ),
                                    tooltip: _tr('delete'),
                                  ),
                                ],
                              ),
                              Text(
                                '${batch.species == EggSpecies.chicken ? '🐔' : '🦆'}  ${batch.eggCount} eggs • ${batch.daysRemaining} ${_tr('days_left')}',
                                style: TextStyle(
                                  fontSize: 12.5,
                                  color: Colors.grey.shade700,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              const SizedBox(height: 8),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 5,
                                ),
                                decoration: BoxDecoration(
                                  color: accent.withValues(alpha: 0.12),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Text(
                                  _stageLabel(batch.stage),
                                  style: TextStyle(
                                    color: accent,
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                '${_tr('expected_hatch')}: $hatchStr',
                                style: TextStyle(
                                  fontSize: 11.5,
                                  color: Colors.grey.shade600,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        Expanded(
                          child: _MetricChip(
                            label: _tr('temperature'),
                            value: batch.recommendedTempC,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: _MetricChip(
                            label: _tr('humidity'),
                            value: batch.recommendedHumidity,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: _MetricChip(
                            label: _tr('turning'),
                            value: '${batch.turningPerDay}x',
                          ),
                        ),
                      ],
                    ),
                    if (batch.notes.isNotEmpty) ...[
                      const SizedBox(height: 10),
                      Text(
                        batch.notes,
                        style: TextStyle(
                          fontSize: 12.5,
                          color: Colors.grey.shade700,
                        ),
                      ),
                    ],
                    const SizedBox(height: 10),
                    Align(
                      alignment: AlignmentDirectional.centerEnd,
                      child: TextButton.icon(
                        onPressed: () {
                          final prompt =
                              'My ${batch.species.name} egg batch "${batch.name}" is on Day ${batch.clampedDay} of ${batch.totalDays} (${_stageLabel(batch.stage)}). What temperature, humidity, and care steps should I follow today?';
                          widget.onAskAI(animalKey, prompt);
                        },
                        icon: const Icon(Icons.auto_awesome_rounded, size: 16),
                        label: Text('${_tr('ask_ai_about')} ${_tr('day')} ${batch.clampedDay}'),
                      ),
                    ),
                  ],
                ),
              );
            }),
        ],
      ),
    );
  }
}

class _MetricChip extends StatelessWidget {
  final String label;
  final String value;

  const _MetricChip({
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 9, horizontal: 8),
      decoration: BoxDecoration(
        color: const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Column(
        children: [
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 10.5,
              color: Colors.grey.shade600,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            value,
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }
}
