import 'package:flutter_tts/flutter_tts.dart';

/// Thin wrapper around flutter_tts with child-friendly defaults.
///
/// - Language: en-US
/// - Slow, calm pace (rate ~0.45) so a 4-year-old can follow.
/// - Slightly higher pitch (1.2) for a warm, friendly voice.
/// - Calm mode: even slower and a touch softer.
///
/// All calls are guarded: a missing TTS engine (e.g. on Linux) must
/// never crash the app — errors are swallowed silently.
class TtsService {
  TtsService({this._calmMode = false});

  final FlutterTts _tts = FlutterTts();
  bool _calmMode;
  bool _ready = false;

  /// Configure the engine. Safe to call more than once.
  Future<void> init() async {
    try {
      await _tts.setLanguage('en-US');
      await _applyVoiceSettings();
      _ready = true;
    } catch (_) {
      // No TTS engine available (e.g. Linux desktop) — stay silent.
      _ready = false;
    }
  }

  Future<void> _applyVoiceSettings() async {
    try {
      await _tts.setSpeechRate(_calmMode ? 0.38 : 0.45);
      await _tts.setPitch(_calmMode ? 1.1 : 1.2);
      await _tts.setVolume(1.0);
    } catch (_) {
      // Ignore — engine may be unavailable.
    }
  }

  /// Update calm mode and re-apply voice settings.
  Future<void> setCalmMode(bool calmMode) async {
    _calmMode = calmMode;
    if (_ready) {
      await _applyVoiceSettings();
    }
  }

  /// Speak [text], stopping anything currently being spoken first.
  Future<void> speak(String text) async {
    if (!_ready || text.trim().isEmpty) return;
    try {
      await _tts.stop();
      await _tts.speak(text);
    } catch (_) {
      // Ignore TTS errors — the game must keep working without voice.
    }
  }

  /// Stop any speech immediately.
  Future<void> stop() async {
    if (!_ready) return;
    try {
      await _tts.stop();
    } catch (_) {}
  }

  Future<void> dispose() async {
    try {
      await _tts.stop();
    } catch (_) {}
  }
}
