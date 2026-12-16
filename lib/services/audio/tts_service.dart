import 'dart:async';

import 'package:flutter_tts/flutter_tts.dart';

import 'speech_text.dart';

/// Thin wrapper around flutter_tts with child-friendly defaults.
///
/// - Language: en-US by default; Arabic (`ar-EG`, falling back to
///   `ar`) for Numbers Island phrases. The language is switched per
///   utterance by [speakAndWait], never mid-phrase.
/// - Slow, calm pace (rate ~0.45) so a 4-year-old can follow.
/// - Slightly higher pitch (1.2) for a warm, friendly voice.
/// - Calm mode: slower (0.34), lower pitch (1.05), and softer.
///
/// [speakAndWait] is designed to be called only by `SpeechQueue`, one
/// utterance at a time. It never stops an utterance to make room for
/// the next one. Completion is signalled by whichever arrives first:
/// flutter_tts' awaited speak future or its completion/cancel/error
/// handler. The queue supplies a generous timeout as a final guard.
///
/// All calls are guarded: a missing TTS engine (e.g. on Linux) must
/// never crash the app — errors are swallowed silently.
class TtsService {
  TtsService({this._calmMode = false});

  static const double normalSpeechRate = 0.45;
  static const double calmSpeechRate = 0.34;
  static const double normalPitch = 1.2;
  static const double calmPitch = 1.05;
  static const double normalVolume = 1.0;
  static const double calmVolume = 0.90;

  final FlutterTts _tts = FlutterTts();
  bool _calmMode;
  bool _ready = false;
  String _language = 'en-US';
  bool _speaking = false;
  bool _calmSettingsPending = false;
  Completer<void>? _activeCompleter;

  bool get isSpeaking => _speaking;

  /// Configure the engine. Safe to call more than once.
  Future<void> init() async {
    try {
      _tts.setCompletionHandler(_finishActive);
      _tts.setCancelHandler(_finishActive);
      _tts.setErrorHandler((_) => _finishActive());
      await _tts.awaitSpeakCompletion(true);
      await _tts.setLanguage('en-US');
      _language = 'en-US';
      await _applyVoiceSettings();
      _ready = true;
    } catch (_) {
      // No TTS engine available (e.g. Linux desktop) — stay silent.
      _ready = false;
    }
  }

  Future<void> _applyVoiceSettings() async {
    try {
      await _tts.setSpeechRate(_calmMode ? calmSpeechRate : normalSpeechRate);
      await _tts.setPitch(_calmMode ? calmPitch : normalPitch);
      await _tts.setVolume(_calmMode ? calmVolume : normalVolume);
    } catch (_) {
      // Ignore — engine may be unavailable.
    }
  }

  /// Update calm mode without disturbing an utterance in progress.
  ///
  /// Changing rate/pitch on some engines mutates the active utterance,
  /// so while speech is playing the new settings are deferred until
  /// that phrase has completely finished.
  Future<void> setCalmMode(bool calmMode) async {
    _calmMode = calmMode;
    if (!_ready) return;
    if (_speaking) {
      _calmSettingsPending = true;
      return;
    }
    await _applyVoiceSettings();
  }

  void _finishActive() {
    final Completer<void>? completer = _activeCompleter;
    if (completer != null && !completer.isCompleted) {
      completer.complete();
    }
  }

  /// Switch the engine to [language] if it is not already active.
  ///
  /// Arabic asks for `ar-EG` first and falls back to plain `ar` when
  /// the engine has no Egyptian voice. Best-effort: a failed switch
  /// leaves the previous language in place and speech still plays.
  Future<void> _ensureLanguage(String language) async {
    if (_language == language) return;
    try {
      final dynamic result = await _tts.setLanguage(language);
      if (result == 1) {
        _language = language;
        return;
      }
      if (language.startsWith('ar')) {
        final dynamic fallback = await _tts.setLanguage('ar');
        if (fallback == 1) _language = 'ar';
      }
    } catch (_) {
      // Keep the previous language; the game must keep working.
    }
  }

  /// Speak [text] in [language] and complete only when the utterance
  /// finishes.
  ///
  /// The caller must serialize requests (SpeechQueue does). Unlike the
  /// old implementation, this does not call stop() first: stopping was
  /// the direct cause of praise and words being clipped mid-phrase.
  Future<void> speakAndWait(String text, String language) async {
    // Final guard: punctuation/symbols must never reach the engine,
    // because some voices pronounce them by name ("exclamation
    // point"). AudioService already sanitizes; this keeps the
    // guarantee even if a future caller bypasses it.
    final String spoken = sanitizeSpeechText(text);
    if (!_ready || spoken.isEmpty) return;

    final Completer<void> completer = Completer<void>();
    _activeCompleter = completer;
    _speaking = true;
    try {
      await _ensureLanguage(language);
      final Future<dynamic> platformFuture = _tts.speak(spoken);
      unawaited(
        platformFuture.then<void>(
          (_) => _finishActive(),
          onError: (_) => _finishActive(),
        ),
      );
      await completer.future;
    } catch (_) {
      // Ignore TTS errors — the game must keep working without voice.
    } finally {
      _speaking = false;
      if (identical(_activeCompleter, completer)) {
        _activeCompleter = null;
      }
      if (_calmSettingsPending) {
        _calmSettingsPending = false;
        await _applyVoiceSettings();
      }
    }
  }

  /// Stop speech immediately. Reserved for explicit mute/dispose and
  /// the queue's stale-utterance timeout fallback.
  Future<void> stop() async {
    if (!_ready) {
      _finishActive();
      return;
    }
    try {
      await _tts.stop();
    } catch (_) {
    } finally {
      _finishActive();
    }
  }

  Future<void> dispose() async {
    await stop();
  }
}
