import 'dart:math' as math;
import 'dart:typed_data';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

enum SoundEffect {
  startup,
  tap,
  tabSwitch,
  success,
  error,
  warning,
  send,
  receive,
  delete,
}

class _Tone {
  final double freqStart;
  final double freqEnd;
  final int startMs;
  final int durationMs;
  final double gain;
  final double harmonic;

  const _Tone({
    required this.freqStart,
    double? freqEnd,
    this.startMs = 0,
    required this.durationMs,
    this.gain = 0.45,
    this.harmonic = 0.16,
  }) : freqEnd = freqEnd ?? freqStart;
}

class SoundService {
  static const String _prefKey = 'farmai_sound_enabled_v1';
  static const int _sampleRate = 22050;

  static final AudioPlayer _player = AudioPlayer();
  static final Map<SoundEffect, Uint8List> _cache = {};

  static bool _initialized = false;
  static bool _enabled = true;

  static bool get isEnabled => _enabled;

  static Future<void> init() async {
    if (_initialized) return;
    _initialized = true;
    try {
      final prefs = await SharedPreferences.getInstance();
      _enabled = prefs.getBool(_prefKey) ?? true;
      await _player.setReleaseMode(ReleaseMode.stop);
    } catch (_) {}
  }

  static Future<void> setEnabled(bool enabled) async {
    _enabled = enabled;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_prefKey, enabled);
      if (enabled) {
        await play(SoundEffect.tap);
      }
    } catch (_) {}
  }

  static Future<void> toggle() => setEnabled(!_enabled);

  static Future<void> play(SoundEffect effect) async {
    _triggerHaptic(effect);
    if (!_enabled) return;

    try {
      final bytes = _cache.putIfAbsent(effect, () => _buildEffect(effect));
      await _player.stop();
      await _player.play(
        BytesSource(bytes, mimeType: 'audio/wav'),
        volume: _volumeFor(effect),
      );
    } catch (_) {
      // Never crash if audio hardware is busy or muted.
    }
  }

  static double _volumeFor(SoundEffect effect) {
    switch (effect) {
      case SoundEffect.tap:
      case SoundEffect.tabSwitch:
        return 0.45;
      case SoundEffect.send:
        return 0.55;
      case SoundEffect.receive:
      case SoundEffect.startup:
        return 0.72;
      case SoundEffect.success:
      case SoundEffect.warning:
      case SoundEffect.error:
      case SoundEffect.delete:
        return 0.80;
    }
  }

  static void _triggerHaptic(SoundEffect effect) {
    try {
      switch (effect) {
        case SoundEffect.tap:
        case SoundEffect.tabSwitch:
          HapticFeedback.selectionClick();
          break;
        case SoundEffect.send:
        case SoundEffect.success:
        case SoundEffect.receive:
          HapticFeedback.lightImpact();
          break;
        case SoundEffect.warning:
        case SoundEffect.error:
        case SoundEffect.delete:
          HapticFeedback.mediumImpact();
          break;
        case SoundEffect.startup:
          break;
      }
    } catch (_) {}
  }

  static Uint8List _buildEffect(SoundEffect effect) {
    switch (effect) {
      case SoundEffect.startup:
        // Warm farm sunrise 4-note arpeggio (C5 -> E5 -> G5 -> C6)
        return _synthesize([
          const _Tone(freqStart: 523.25, startMs: 0, durationMs: 220, gain: 0.34),
          const _Tone(freqStart: 659.25, startMs: 110, durationMs: 240, gain: 0.36),
          const _Tone(freqStart: 783.99, startMs: 220, durationMs: 260, gain: 0.38),
          const _Tone(freqStart: 1046.5, startMs: 340, durationMs: 360, gain: 0.40),
        ]);

      case SoundEffect.tap:
        // Crisp bubbly button click
        return _synthesize([
          const _Tone(
            freqStart: 680,
            freqEnd: 520,
            durationMs: 48,
            gain: 0.42,
            harmonic: 0.10,
          ),
        ]);

      case SoundEffect.tabSwitch:
        // Smooth subtle rising tick
        return _synthesize([
          const _Tone(
            freqStart: 460,
            freqEnd: 690,
            durationMs: 65,
            gain: 0.38,
            harmonic: 0.12,
          ),
        ]);

      case SoundEffect.success:
        // Cheerful 3-note chime (C5 -> E5 -> G5)
        return _synthesize([
          const _Tone(freqStart: 523.25, startMs: 0, durationMs: 130, gain: 0.40),
          const _Tone(freqStart: 659.25, startMs: 90, durationMs: 140, gain: 0.42),
          const _Tone(freqStart: 783.99, startMs: 185, durationMs: 240, gain: 0.46),
        ]);

      case SoundEffect.error:
        // Gentle double low alert tone
        return _synthesize([
          const _Tone(
            freqStart: 290,
            freqEnd: 240,
            startMs: 0,
            durationMs: 115,
            gain: 0.48,
            harmonic: 0.25,
          ),
          const _Tone(
            freqStart: 220,
            freqEnd: 175,
            startMs: 135,
            durationMs: 165,
            gain: 0.48,
            harmonic: 0.25,
          ),
        ]);

      case SoundEffect.warning:
        // Two crisp notification ticks
        return _synthesize([
          const _Tone(freqStart: 880, startMs: 0, durationMs: 85, gain: 0.38),
          const _Tone(freqStart: 880, startMs: 120, durationMs: 115, gain: 0.40),
        ]);

      case SoundEffect.send:
        // Light swoosh pop for AI chat send
        return _synthesize([
          const _Tone(
            freqStart: 520,
            freqEnd: 940,
            durationMs: 80,
            gain: 0.40,
            harmonic: 0.10,
          ),
        ]);

      case SoundEffect.receive:
        // Warm 2-note notification ding for AI Vet reply
        return _synthesize([
          const _Tone(freqStart: 739.99, startMs: 0, durationMs: 120, gain: 0.36),
          const _Tone(freqStart: 987.77, startMs: 90, durationMs: 200, gain: 0.42),
        ]);

      case SoundEffect.delete:
        // Soft descending tone for delete/clear
        return _synthesize([
          const _Tone(
            freqStart: 470,
            freqEnd: 190,
            durationMs: 175,
            gain: 0.42,
            harmonic: 0.18,
          ),
        ]);
    }
  }

  static Uint8List _synthesize(List<_Tone> tones) {
    var totalMs = 0;
    for (final tone in tones) {
      final end = tone.startMs + tone.durationMs;
      if (end > totalMs) totalMs = end;
    }
    totalMs += 20; // tiny tail silence to avoid abrupt end pop

    final sampleCount = (_sampleRate * totalMs) ~/ 1000;
    final mix = Float64List(sampleCount);

    for (final tone in tones) {
      final startSample = (_sampleRate * tone.startMs) ~/ 1000;
      final length = (_sampleRate * tone.durationMs) ~/ 1000;
      if (length <= 0) continue;

      final attackSamples = math.max(1, (_sampleRate * 6) ~/ 1000);
      double phase = 0.0;

      for (var i = 0; i < length; i++) {
        final idx = startSample + i;
        if (idx >= sampleCount) break;

        final progress = i / length;
        final freq = tone.freqStart + (tone.freqEnd - tone.freqStart) * progress;
        phase += (2 * math.pi * freq) / _sampleRate;

        // Smooth attack + exponential fade-out envelope (zero clicks!)
        final env = i < attackSamples
            ? (i / attackSamples)
            : math.pow(1.0 - ((i - attackSamples) / math.max(1, length - attackSamples)), 1.65)
                .toDouble();

        final wave = math.sin(phase) + (tone.harmonic * math.sin(phase * 2.0));
        mix[idx] += wave * tone.gain * env;
      }
    }

    return _encodeWavPcm16(mix);
  }

  static Uint8List _encodeWavPcm16(Float64List samples) {
    final dataSize = samples.length * 2;
    final fileSize = 44 + dataSize;
    final buffer = ByteData(fileSize);

    // RIFF header
    _writeAscii(buffer, 0, 'RIFF');
    buffer.setUint32(4, 36 + dataSize, Endian.little);
    _writeAscii(buffer, 8, 'WAVE');

    // fmt chunk
    _writeAscii(buffer, 12, 'fmt ');
    buffer.setUint32(16, 16, Endian.little);
    buffer.setUint16(20, 1, Endian.little); // PCM
    buffer.setUint16(22, 1, Endian.little); // Mono
    buffer.setUint32(24, _sampleRate, Endian.little);
    buffer.setUint32(28, _sampleRate * 2, Endian.little); // ByteRate
    buffer.setUint16(32, 2, Endian.little); // BlockAlign
    buffer.setUint16(34, 16, Endian.little); // BitsPerSample

    // data chunk
    _writeAscii(buffer, 36, 'data');
    buffer.setUint32(40, dataSize, Endian.little);

    for (var i = 0; i < samples.length; i++) {
      final clamped = samples[i].clamp(-0.95, 0.95);
      buffer.setInt16(44 + (i * 2), (clamped * 32767).round(), Endian.little);
    }

    return buffer.buffer.asUint8List();
  }

  static void _writeAscii(ByteData data, int offset, String value) {
    for (var i = 0; i < value.length; i++) {
      data.setUint8(offset + i, value.codeUnitAt(i));
    }
  }
}
