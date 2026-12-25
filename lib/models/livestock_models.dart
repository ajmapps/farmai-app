import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';

/// Strict 100% Halal livestock species supported by FarmAI.
enum HalalAnimalType {
  hen,
  rooster,
  goat,
  cow,
  sheep,
  buffalo,
  duck,
}

class LivestockProfile {
  final HalalAnimalType type;
  final String key;
  final String emoji;
  final Color primaryColor;
  final Color accentColor;
  final int? incubationDays;
  final String normalTempRange;
  final String housingTipKey;

  const LivestockProfile({
    required this.type,
    required this.key,
    required this.emoji,
    required this.primaryColor,
    required this.accentColor,
    this.incubationDays,
    required this.normalTempRange,
    required this.housingTipKey,
  });

  bool get canHatchEggs => incubationDays != null;
}

const List<LivestockProfile> kHalalLivestock = [
  LivestockProfile(
    type: HalalAnimalType.hen,
    key: 'hen',
    emoji: '🐔',
    primaryColor: Color(0xFFD97706),
    accentColor: Color(0xFFFEF3C7),
    incubationDays: 21,
    normalTempRange: '40.6 - 41.7 °C',
    housingTipKey: 'tip_hen',
  ),
  LivestockProfile(
    type: HalalAnimalType.rooster,
    key: 'rooster',
    emoji: '🐓',
    primaryColor: Color(0xFFB45309),
    accentColor: Color(0xFFFDE68A),
    normalTempRange: '40.6 - 41.7 °C',
    housingTipKey: 'tip_rooster',
  ),
  LivestockProfile(
    type: HalalAnimalType.goat,
    key: 'goat',
    emoji: '🐐',
    primaryColor: Color(0xFF0F766E),
    accentColor: Color(0xFFCCFBF1),
    normalTempRange: '38.5 - 39.7 °C',
    housingTipKey: 'tip_goat',
  ),
  LivestockProfile(
    type: HalalAnimalType.cow,
    key: 'cow',
    emoji: '🐄',
    primaryColor: Color(0xFF15803D),
    accentColor: Color(0xFFDCFCE7),
    normalTempRange: '38.0 - 39.3 °C',
    housingTipKey: 'tip_cow',
  ),
  LivestockProfile(
    type: HalalAnimalType.sheep,
    key: 'sheep',
    emoji: '🐑',
    primaryColor: Color(0xFF4F46E5),
    accentColor: Color(0xFFE0E7FF),
    normalTempRange: '38.3 - 39.9 °C',
    housingTipKey: 'tip_sheep',
  ),
  LivestockProfile(
    type: HalalAnimalType.buffalo,
    key: 'buffalo',
    emoji: '🐃',
    primaryColor: Color(0xFF334155),
    accentColor: Color(0xFFE2E8F0),
    normalTempRange: '37.5 - 38.7 °C',
    housingTipKey: 'tip_buffalo',
  ),
  LivestockProfile(
    type: HalalAnimalType.duck,
    key: 'duck',
    emoji: '🦆',
    primaryColor: Color(0xFF0284C7),
    accentColor: Color(0xFFE0F2FE),
    incubationDays: 28,
    normalTempRange: '40.5 - 41.8 °C',
    housingTipKey: 'tip_duck',
  ),
];

enum EggSpecies {
  chicken,
  duck,
}

enum HatchStage {
  incubation,
  candling,
  lockdown,
  hatchDay,
  completed,
}

class EggHatchBatch {
  final String id;
  final String name;
  final EggSpecies species;
  final int eggCount;
  final DateTime startDate;
  final String notes;

  const EggHatchBatch({
    required this.id,
    required this.name,
    required this.species,
    required this.eggCount,
    required this.startDate,
    this.notes = '',
  });

  int get totalDays => species == EggSpecies.chicken ? 21 : 28;

  DateTime get expectedHatchDate =>
      DateTime(startDate.year, startDate.month, startDate.day)
          .add(Duration(days: totalDays));

  int get daysElapsed {
    final start = DateTime(startDate.year, startDate.month, startDate.day);
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final diff = today.difference(start).inDays + 1;
    if (diff < 1) return 1;
    return diff;
  }

  int get clampedDay => daysElapsed.clamp(1, totalDays);

  int get daysRemaining {
    final remaining = totalDays - daysElapsed;
    return remaining < 0 ? 0 : remaining;
  }

  double get progress => (daysElapsed / totalDays).clamp(0.0, 1.0);

  HatchStage get stage {
    if (daysElapsed > totalDays) return HatchStage.completed;
    if (daysElapsed == totalDays) return HatchStage.hatchDay;
    if (species == EggSpecies.chicken) {
      if (daysElapsed >= 18) return HatchStage.lockdown;
      if (daysElapsed >= 7 && daysElapsed <= 10) return HatchStage.candling;
      return HatchStage.incubation;
    } else {
      if (daysElapsed >= 25) return HatchStage.lockdown;
      if (daysElapsed >= 7 && daysElapsed <= 10) return HatchStage.candling;
      return HatchStage.incubation;
    }
  }

  String get recommendedTempC => '37.5 °C';

  String get recommendedHumidity {
    if (stage == HatchStage.lockdown || stage == HatchStage.hatchDay) {
      return species == EggSpecies.chicken ? '65 - 70%' : '75 - 80%';
    }
    return species == EggSpecies.chicken ? '50 - 55%' : '55 - 60%';
  }

  int get turningPerDay =>
      (stage == HatchStage.lockdown ||
              stage == HatchStage.hatchDay ||
              stage == HatchStage.completed)
          ? 0
          : 5;

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'species': species.name,
        'eggCount': eggCount,
        'startDate': startDate.toIso8601String(),
        'notes': notes,
      };

  factory EggHatchBatch.fromJson(Map<String, dynamic> json) {
    final speciesStr = (json['species'] as String?) ?? 'chicken';
    return EggHatchBatch(
      id: (json['id'] as String?) ??
          DateTime.now().millisecondsSinceEpoch.toString(),
      name: (json['name'] as String?) ?? 'Batch',
      species: speciesStr == 'duck' ? EggSpecies.duck : EggSpecies.chicken,
      eggCount: (json['eggCount'] as int?) ?? 12,
      startDate: DateTime.tryParse((json['startDate'] as String?) ?? '') ??
          DateTime.now(),
      notes: (json['notes'] as String?) ?? '',
    );
  }
}

class ChatMessage {
  final String id;
  final String text;
  final bool isUser;
  final DateTime timestamp;
  final String animalKey;
  final bool isError;
  final String imageBase64;

  /// Cached once at creation so chat photo bubbles never flicker.
  final Uint8List? imageBytes;

  ChatMessage({
    required this.id,
    required this.text,
    required this.isUser,
    required this.timestamp,
    this.animalKey = 'general',
    this.isError = false,
    this.imageBase64 = '',
  }) : imageBytes = _decodeSafe(imageBase64);

  static Uint8List? _decodeSafe(String raw) {
    if (raw.isEmpty) return null;
    try {
      return base64Decode(raw);
    } catch (_) {
      return null;
    }
  }
}
