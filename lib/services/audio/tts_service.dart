import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_tts/flutter_tts.dart';

import 'speech_text.dart';

/// The slice of the platform TTS engine [TtsService] needs.
///
/// Abstracted so the start-detection, retry, voice-selection, and
/// warm-up logic can be unit-tested with a fake engine: the real
/// engine's failure modes (an utterance silently dropped by a web
/// browser, voices that load late) cannot be reproduced in a test
/// environment, but the recovery behaviour can.
abstract class TtsEngine {
  void setStartHandler(VoidCallback callback);
  void setCompletionHandler(VoidCallback callback);
  void setCancelHandler(VoidCallback callback);
  void setErrorHandler(void Function(dynamic message) callback);
  Future<dynamic> awaitSpeakCompletion(bool awaitCompletion);
  Future<dynamic> setLanguage(String language);
  Future<dynamic> setVoice(Map<String, String> voice);
  Future<dynamic> getVoices();
  Future<dynamic> setSpeechRate(double rate);
  Future<dynamic> setPitch(double pitch);
  Future<dynamic> setVolume(double volume);
  Future<dynamic> speak(String text);
  Future<dynamic> stop();
}

/// [TtsEngine] backed by flutter_tts.
class FlutterTtsEngine implements TtsEngine {
  final FlutterTts _tts = FlutterTts();

  @override
  void setStartHandler(VoidCallback callback) =>
      _tts.setStartHandler(callback);

  @override
  void setCompletionHandler(VoidCallback callback) =>
      _tts.setCompletionHandler(callback);

  @override
  void setCancelHandler(VoidCallback callback) =>
      _tts.setCancelHandler(callback);

  @override
  void setErrorHandler(void Function(dynamic message) callback) =>
      _tts.setErrorHandler(callback);

  @override
  Future<dynamic> awaitSpeakCompletion(bool awaitCompletion) =>
      _tts.awaitSpeakCompletion(awaitCompletion);

  @override
  Future<dynamic> setLanguage(String language) => _tts.setLanguage(language);

  @override
  Future<dynamic> setVoice(Map<String, String> voice) => _tts.setVoice(voice);

  @override
  Future<dynamic> getVoices() => _tts.getVoices;

  @override
  Future<dynamic> setSpeechRate(double rate) => _tts.setSpeechRate(rate);

  @override
  Future<dynamic> setPitch(double pitch) => _tts.setPitch(pitch);

  @override
  Future<dynamic> setVolume(double volume) => _tts.setVolume(volume);

  @override
  Future<dynamic> speak(String text) => _tts.speak(text);

  @override
  Future<dynamic> stop() => _tts.stop();
}

/// Thin wrapper around flutter_tts with child-friendly defaults.
///
/// - Language: en-US by default; Arabic (`ar-EG`, falling back to
///   any Arabic voice such as `ar-SA`) for Numbers Island phrases.
///   The language is switched per utterance by [speakAndWait], never
///   mid-phrase.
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
/// Web robustness (the hear-game prompt was silently dropped on a
/// real device while tap-driven speech worked):
///
/// - **Voices load late on web.** `setLanguage` on web reports
///   success even when no matching voice exists yet, so trusting it
///   once left Arabic phrases on an English voice forever. Voice
///   selection here inspects the real voice list, picks an actual
///   matching voice (exact locale, then same language family), and
///   only caches the choice once a voice was really selected; until
///   then every speak retries selection.
/// - **Browsers may drop utterances issued outside a user
///   gesture** (notably iOS Safari): a prompt spoken from a timer
///   can vanish with no start, end, or error event. [warmUp] is
///   called synchronously from tap handlers to unlock the engine
///   inside the gesture, and [speakAndWait] watches for the start
///   event: if an utterance has not started within
///   [startTimeout], it is cancelled and re-issued once.
///
/// All calls are guarded: a missing TTS engine (e.g. on Linux) must
/// never crash the app — errors are swallowed silently.
class TtsService {
  TtsService({
    this._calmMode = false,
    TtsEngine? engine,
    this.startTimeout = const Duration(milliseconds: 1200),
    this.voicePollInterval = const Duration(milliseconds: 120),
    this.voicePollAttempts = 5,
  }) : _engine = engine ?? FlutterTtsEngine();

  static const double normalSpeechRate = 0.45;
  static const double calmSpeechRate = 0.34;
  static const double normalPitch = 1.2;
  static const double calmPitch = 1.05;
  static const double normalVolume = 1.0;
  static const double calmVolume = 0.90;

  /// How long to wait for an utterance's start event before
  /// treating it as dropped and re-issuing it once.
  final Duration startTimeout;

  /// Web voice lists populate asynchronously; poll briefly for a
  /// matching voice before giving up for this utterance.
  final Duration voicePollInterval;
  final int voicePollAttempts;

  final TtsEngine _engine;
  bool _calmMode;
  bool _ready = false;
  bool _speaking = false;
  bool _calmSettingsPending = false;
  Completer<void>? _activeCompleter;
  Completer<void>? _startCompleter;

  /// Language a real voice was selected for. Null until selection
  /// is confirmed against the engine's voice list, so a too-early
  /// first attempt never poisons later speech.
  String? _confirmedLanguage;

  bool _warmingUp = false;
  Completer<void>? _warmUpCompleter;

  bool get isSpeaking => _speaking;

  /// Configure the engine. Safe to call more than once.
  Future<void> init() async {
    try {
      _engine.setStartHandler(_markStarted);
      _engine.setCompletionHandler(_finishActive);
      _engine.setCancelHandler(_finishActive);
      _engine.setErrorHandler((_) => _finishActive());
      await _engine.awaitSpeakCompletion(true);
      await _engine.setLanguage('en-US');
      await _applyVoiceSettings();
      _ready = true;
    } catch (_) {
      // No TTS engine available (e.g. Linux desktop) — stay silent.
      _ready = false;
    }
  }

  Future<void> _applyVoiceSettings() async {
    try {
      await _engine.setSpeechRate(
        _calmMode ? calmSpeechRate : normalSpeechRate,
      );
      await _engine.setPitch(_calmMode ? calmPitch : normalPitch);
      await _engine.setVolume(_calmMode ? calmVolume : normalVolume);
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

  void _markStarted() {
    final Completer<void>? completer = _startCompleter;
    if (completer != null && !completer.isCompleted) {
      completer.complete();
    }
  }

  void _finishActive() {
    // A finished utterance has by definition started; release any
    // start waiter so it never mistakes completion for a drop.
    _markStarted();
    final Completer<void>? completer = _activeCompleter;
    if (completer != null && !completer.isCompleted) {
      completer.complete();
    }
  }

  /// One voice from the engine's list: display name + BCP-47 locale.
  ({String name, String locale})? _pickVoice(
    List<({String name, String locale})> voices,
    String language,
  ) {
    final String wanted = language.toLowerCase();
    final String family = wanted.split('-').first;
    ({String name, String locale})? familyMatch;
    for (final voice in voices) {
      final String locale = voice.locale.toLowerCase();
      if (locale == wanted || locale.startsWith('$wanted-')) return voice;
      if (familyMatch == null &&
          (locale == family || locale.startsWith('$family-'))) {
        familyMatch = voice;
      }
    }
    return familyMatch;
  }

  Future<List<({String name, String locale})>> _fetchVoices() async {
    try {
      final dynamic raw = await _engine.getVoices();
      if (raw is! List) return const [];
      final List<({String name, String locale})> voices =
          <({String name, String locale})>[];
      for (final dynamic entry in raw) {
        if (entry is Map) {
          final String name = '${entry['name'] ?? ''}';
          final String locale = '${entry['locale'] ?? ''}';
          if (locale.isNotEmpty) voices.add((name: name, locale: locale));
        }
      }
      return voices;
    } catch (_) {
      return const [];
    }
  }

  /// Select a real voice for [language] if one is not confirmed yet.
  ///
  /// Unlike a bare `setLanguage` (which web reports as successful
  /// even with no matching voice), this checks the engine's voice
  /// list and explicitly sets a matching voice — `ar-EG` requests
  /// happily land on an `ar-SA` voice. Only a confirmed selection
  /// is cached; if no voice matches yet (web lists load late), the
  /// next speak tries again instead of speaking Arabic through an
  /// English voice.
  Future<void> _ensureLanguage(String language) async {
    if (_confirmedLanguage == language) return;
    try {
      for (int attempt = 0; attempt < voicePollAttempts; attempt++) {
        final List<({String name, String locale})> voices =
            await _fetchVoices();
        final ({String name, String locale})? voice = _pickVoice(
          voices,
          language,
        );
        if (voice != null) {
          if (voice.name.isNotEmpty) {
            await _engine.setVoice(<String, String>{
              'name': voice.name,
              'locale': voice.locale,
            });
          }
          await _engine.setLanguage(voice.locale);
          _confirmedLanguage = language;
          return;
        }
        if (voices.isNotEmpty) break; // List loaded; no match exists.
        if (attempt + 1 < voicePollAttempts) {
          await Future<void>.delayed(voicePollInterval);
        }
      }
      // No confirmed voice: still ask the engine for the language
      // (native engines resolve this themselves), but do not cache
      // the choice — a later speak retries against a fuller list.
      final String family = language.split('-').first;
      await _engine.setLanguage(language);
      if (family != language) await _engine.setLanguage(family);
    } catch (_) {
      // Keep speaking with whatever voice is active; the game must
      // keep working.
    }
  }

  /// Warm the engine up inside a user gesture.
  ///
  /// Call synchronously from tap handlers (fire-and-forget). Web
  /// browsers — iOS Safari in particular — can silently drop
  /// utterances issued outside a user gesture, and their voice
  /// lists load asynchronously. Warming up loads/selects the voice
  /// for [language] and speaks a silent unlock utterance while the
  /// gesture's activation is live, so a prompt issued a moment
  /// later (navigation, timers) is actually heard. A no-op while
  /// speech is playing or another warm-up is running.
  Future<void> warmUp(String language) async {
    if (_warmingUp || _speaking) return;
    _warmingUp = true;
    final Completer<void> completer = Completer<void>();
    _warmUpCompleter = completer;
    try {
      if (!_ready) await init();
      if (!_ready || _speaking) return;
      await _ensureLanguage(language);
      if (_speaking) return;
      // Silent unlock utterance: volume 0, stopped as soon as it
      // starts (or after a short wait), settings restored after.
      _startCompleter = Completer<void>();
      _activeCompleter = Completer<void>();
      await _engine.setVolume(0.0);
      final Future<dynamic> platformFuture = _engine.speak(
        language.startsWith('ar') ? 'أهلا' : 'hello',
      );
      unawaited(
        platformFuture.then<void>(
          (_) => _finishActive(),
          onError: (_) => _finishActive(),
        ),
      );
      await _waitForStart(const Duration(milliseconds: 700));
      try {
        await _engine.stop();
      } catch (_) {}
      _finishActive();
    } catch (_) {
      // Warm-up is best-effort; real speech retries on its own.
    } finally {
      await _applyVoiceSettings();
      _warmingUp = false;
      if (!completer.isCompleted) completer.complete();
      if (identical(_warmUpCompleter, completer)) {
        _warmUpCompleter = null;
      }
    }
  }

  /// True once the active utterance starts (or finishes); false if
  /// neither happens within [timeout] — the signature of an
  /// utterance a browser dropped without any event.
  Future<bool> _waitForStart(Duration timeout) async {
    final Completer<void>? start = _startCompleter;
    final Completer<void>? active = _activeCompleter;
    if (start == null || active == null) return true;
    try {
      await Future.any(<Future<void>>[start.future, active.future]).timeout(
        timeout,
      );
      return true;
    } on TimeoutException {
      return false;
    }
  }

  /// Speak [text] in [language] and complete only when the utterance
  /// finishes.
  ///
  /// The caller must serialize requests (SpeechQueue does). Unlike the
  /// old implementation, this does not call stop() first: stopping was
  /// the direct cause of praise and words being clipped mid-phrase.
  ///
  /// If the utterance produces no start event within [startTimeout]
  /// (a browser dropped it silently), it is cancelled and re-issued
  /// exactly once; a prompt the child must hear is never left to a
  /// single fragile attempt.
  Future<void> speakAndWait(String text, String language) async {
    // Final guard: punctuation/symbols must never reach the engine,
    // because some voices pronounce them by name ("exclamation
    // point"). AudioService already sanitizes; this keeps the
    // guarantee even if a future caller bypasses it.
    final String spoken = sanitizeSpeechText(text);
    if (!_ready || spoken.isEmpty) return;

    // Never collide with a warm-up unlock utterance.
    final Completer<void>? warmUp = _warmUpCompleter;
    if (warmUp != null) {
      try {
        await warmUp.future.timeout(const Duration(milliseconds: 1500));
      } catch (_) {}
    }

    _speaking = true;
    try {
      await _ensureLanguage(language);
      for (int attempt = 0; attempt < 2; attempt++) {
        final Completer<void> completer = Completer<void>();
        _activeCompleter = completer;
        _startCompleter = Completer<void>();
        final Future<dynamic> platformFuture = _engine.speak(spoken);
        unawaited(
          platformFuture.then<void>(
            (_) => _finishActive(),
            onError: (_) => _finishActive(),
          ),
        );
        final bool started = await _waitForStart(startTimeout);
        if (started || attempt == 1) {
          await completer.future;
          break;
        }
        // No start event: the utterance was dropped silently.
        // Cancel whatever the engine is holding and try once more.
        try {
          await _engine.stop();
        } catch (_) {}
        _finishActive();
      }
    } catch (_) {
      // Ignore TTS errors — the game must keep working without voice.
    } finally {
      _speaking = false;
      _activeCompleter = null;
      _startCompleter = null;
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
      await _engine.stop();
    } catch (_) {
    } finally {
      _finishActive();
    }
  }

  Future<void> dispose() async {
    await stop();
  }
}
