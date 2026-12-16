import 'dart:async';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';

import '../../models/app_settings.dart';
import '../../utils/app_assets.dart';
import '../../utils/constants.dart';
import 'speech_queue.dart';
import 'speech_text.dart';
import 'tts_service.dart';

/// Central audio service for the whole app.
///
/// Two independent channels:
/// - **Speech** — flutter_tts (spoken English words and praise), run
///   through [SpeechQueue]. A started phrase is never clipped by the
///   next prompt, a rapid tap, a rebuild, or a sound effect. Queued
///   praise is protected from being superseded by the next prompt.
/// - **Effects** — local MP3 files via audioplayers (pop / star /
///   cheer). Effects replace only other effects; they never stop or
///   duck speech (the player is configured to mix with other audio).
///
/// Mute is the intentional exception: muting stops speech and effects
/// immediately. Leaving a game clears only queued speech through
/// [clearPendingSpeech], so praise already playing can finish.
///
/// Mute and calm mode are synced from [SettingsService] through
/// [syncFromSettings] and [setMuted]/[setCalmMode]. Calm voice settings
/// are deferred until the current phrase ends.
class AudioService extends ChangeNotifier {
  /// Unhurried pause between Letter Lagoon sequence segments.
  static const Duration normalSequencePause = Duration(milliseconds: 350);

  /// Slightly longer pause in Calm Mode, alongside slower TTS.
  static const Duration calmSequencePause = Duration(milliseconds: 600);

  AudioService() {
    _speechQueue = SpeechQueue(
      player: _tts.speakAndWait,
      stopper: _tts.stop,
      timeoutFor: _speechTimeoutFor,
    );
  }

  final AudioPlayer _sfxPlayer = AudioPlayer();
  final TtsService _tts = TtsService();
  late final SpeechQueue _speechQueue;

  bool _muted = false;
  bool _calmMode = false;
  bool _ready = false;
  int _popCount = 0;

  bool get isMuted => _muted;
  bool get isCalmMode => _calmMode;
  bool get isSpeaking => _speechQueue.isSpeaking;

  Duration _speechTimeoutFor(String text) {
    // A generous deadlock guard only. Normal completion comes from
    // flutter_tts' future/handlers long before this expires.
    final int base = _calmMode ? 1900 : 1600;
    final int perCharacter = _calmMode ? 155 : 115;
    final int milliseconds = base + (text.trim().length * perCharacter);
    return Duration(milliseconds: milliseconds.clamp(2800, 12000));
  }

  /// Initialise players and sync the starting state from [settings].
  Future<void> init(AppSettings settings) async {
    _muted = !settings.soundOn;
    _calmMode = settings.calmMode;
    try {
      // Short effects should mix with Finn's voice, not take audio
      // focus from it or duck it on Android/iOS.
      await _sfxPlayer
          .setAudioContext(
            AudioContextConfig(focus: AudioContextConfigFocus.mixWithOthers)
                .build(),
          )
          .timeout(const Duration(milliseconds: 750));
    } catch (_) {
      // Context configuration is best-effort on unsupported platforms.
    }
    // Warm the tiny bundled SFX cache so the first tap/star/cheer is
    // immediate and works offline. This is best-effort and time-boxed:
    // a cache failure must never block startup or play.
    try {
      await _sfxPlayer.audioCache
          .loadAll(AppAssets.sfx)
          .timeout(const Duration(milliseconds: 900));
    } catch (_) {
      // AssetSource playback will retry lazily; failures are swallowed
      // in _playSfx so gameplay continues silently if needed.
    }
    // Do not let a slow/hung platform TTS call delay first paint.
    // If init completes after this guard, TtsService becomes ready
    // then and later speech works normally.
    try {
      await _tts.init().timeout(const Duration(seconds: 2), onTimeout: () {});
      await _tts.setCalmMode(_calmMode);
    } catch (_) {
      // Speech is supportive only; a missing/broken TTS engine must
      // not prevent bundled SFX or gameplay from working.
    } finally {
      _ready = true;
    }
  }

  /// Keep mute / calm mode in step with the settings service.
  Future<void> syncFromSettings(AppSettings settings) async {
    final bool newMuted = !settings.soundOn;
    final bool newCalm = settings.calmMode;
    final bool changed = newMuted != _muted || newCalm != _calmMode;
    _muted = newMuted;
    _calmMode = newCalm;
    if (changed) {
      if (_muted) {
        await stopAll();
      } else {
        // Unmuting must never replay phrases queued before mute.
        clearPendingSpeech();
      }
      await _tts.setCalmMode(_calmMode);
      notifyListeners();
    }
  }

  /// Stop everything (speech + effects) immediately.
  ///
  /// Reserved for explicit mute/dispose. Normal gameplay, navigation,
  /// celebrations, and effects must not call this.
  Future<void> stopAll() async {
    try {
      await _sfxPlayer.stop();
    } catch (_) {}
    await _speechQueue.stop();
  }

  /// Drop speech that has not started yet, without clipping the
  /// phrase currently playing. Game screens call this on dispose so a
  /// stale prompt cannot speak after the child has left.
  void clearPendingSpeech() {
    _speechQueue.clearPending();
  }

  /// Arabic voice tag for Numbers Island (`ar-EG`, with the TTS
  /// layer falling back to `ar` when no Egyptian voice exists).
  static const String arabicLanguage = 'ar-EG';

  /// Speak [text] in clear, child-friendly speech.
  ///
  /// [language] defaults to English; pass [arabicLanguage] for
  /// Arabic phrases. If Finn is already speaking, [text] becomes
  /// the single pending phrase (replacing any older pending
  /// phrase) and starts only after the current phrase finishes.
  ///
  /// The spoken form is sanitized first (see [sanitizeSpeechText]):
  /// punctuation and symbols are never sent to the speech engine,
  /// because some voices read them aloud by name ("exclamation
  /// point"). A symbols-only string says nothing.
  Future<void> speak(String text, {String language = defaultSpeechLanguage}) {
    if (!_ready || _muted) return Future<void>.value();
    final String spoken = sanitizeSpeechText(text);
    if (spoken.isEmpty) return Future<void>.value();
    return _speechQueue.enqueue(spoken, language: language);
  }

  /// Speak Arabic [text] (Numbers Island prompts and counting).
  Future<void> speakArabic(String text) =>
      speak(text, language: arabicLanguage);

  /// Warm the speech engine up inside a user gesture.
  ///
  /// Call synchronously from tap handlers (fire-and-forget). Web
  /// browsers can silently drop utterances issued outside a user
  /// gesture and load their voice lists late; warming up on the
  /// tap that opens a game unlocks the engine and selects the
  /// voice for [language], so the prompt spoken a moment later is
  /// actually heard. A no-op while speech is playing or queued.
  void warmUpSpeech({String language = defaultSpeechLanguage}) {
    if (!_ready || _muted) return;
    if (_speechQueue.isSpeaking || _speechQueue.hasPending) return;
    unawaited(_tts.warmUp(language));
  }

  /// Speak a prompt the child must hear to keep playing.
  ///
  /// Essential prompts are never dropped from the queue by later
  /// praise or ordinary speech: they play right after any praise
  /// ahead of them. Use for game prompts such as the hear game's
  /// number, where a silently swallowed prompt leaves the child
  /// with nothing to play.
  Future<void> speakEssential(
    String text, {
    String language = defaultSpeechLanguage,
  }) {
    if (!_ready || _muted) return Future<void>.value();
    final String spoken = sanitizeSpeechText(text);
    if (spoken.isEmpty) return Future<void>.value();
    return _speechQueue.enqueue(spoken, essential: true, language: language);
  }

  /// Speak an essential Arabic prompt (Numbers Island).
  Future<void> speakArabicEssential(String text) =>
      speakEssential(text, language: arabicLanguage);

  /// Speak praise/encouragement with protection from supersession.
  ///
  /// If another phrase is still playing, this waits behind it; a
  /// next-round prompt queued afterwards waits behind the praise
  /// instead of replacing it.
  Future<void> speakPraise(
    String text, {
    String language = defaultSpeechLanguage,
  }) {
    if (!_ready || _muted) return Future<void>.value();
    final String spoken = sanitizeSpeechText(text);
    if (spoken.isEmpty) return Future<void>.value();
    return _speechQueue.enqueue(spoken, protected: true, language: language);
  }

  /// Speak Arabic praise/encouragement with supersession protection.
  Future<void> speakArabicPraise(String text) =>
      speakPraise(text, language: arabicLanguage);

  /// Speak a staged learning sequence, such as Letter Lagoon's
  /// sound -> letter -> example word.
  ///
  /// [onStage] fires as each segment starts so the UI can highlight
  /// the matching visual cue. A newer sequence replaces only segments
  /// that have not started; the segment already speaking finishes.
  /// Queued praise plays before a queued sequence, and praise queued
  /// during a sequence waits until the sequence completes.
  ///
  /// Returns `true` only if every segment played. When muted/not
  /// ready, [onFinished] is called asynchronously with `false` so a
  /// highlight can clear instead of getting stuck.
  Future<bool> speakSequence(
    List<String> segments, {
    String language = defaultSpeechLanguage,
    SpeechStageCallback? onStage,
    SpeechSequenceFinished? onFinished,
  }) {
    if (!_ready || _muted) {
      if (onFinished != null) {
        unawaited(Future<void>.microtask(() => onFinished(false)));
      }
      return Future<bool>.value(false);
    }
    return _speechQueue.enqueueSequence(
      segments.map(sanitizeSpeechText).toList(growable: false),
      pause: _calmMode ? calmSequencePause : normalSequencePause,
      language: language,
      onStage: onStage,
      onFinished: onFinished,
    );
  }

  /// Play a short sound effect without touching speech.
  ///
  /// Effects are intentionally child-soft and mixed under Finn's
  /// voice. Each effect has its own volume/playback rate; Calm Mode
  /// lowers and slightly slows all of them. Replacing the previous
  /// effect on this dedicated player never stops TTS.
  Future<void> _playSfx(
    String assetPath, {
    required double volume,
    required double playbackRate,
  }) async {
    if (!_ready || _muted) return;
    try {
      await _sfxPlayer.stop();
      await _sfxPlayer.setVolume(volume.clamp(0.0, 1.0));
      await _sfxPlayer.setPlaybackRate(playbackRate);
      await _sfxPlayer.play(AssetSource(assetPath));
    } catch (_) {
      // Missing/corrupt asset must never crash the game.
    }
  }

  /// Soft bubble pop (taps, card flips). A tiny alternating rate
  /// variation keeps repeated taps from sounding mechanical/loud.
  Future<void> playPop() {
    _popCount += 1;
    final double variation = _popCount.isEven ? 0.03 : -0.02;
    return _playSfx(
      AppConstants.sfxPop,
      volume: _calmMode ? 0.25 : 0.42,
      playbackRate: (_calmMode ? 0.92 : 1.0) + variation,
    );
  }

  /// Gentle star chime (earning a star).
  Future<void> playStar() => _playSfx(
    AppConstants.sfxStar,
    volume: _calmMode ? 0.34 : 0.55,
    playbackRate: _calmMode ? 0.92 : 1.0,
  );

  /// Soft cheerful arpeggio (celebrations).
  Future<void> playCheer() => _playSfx(
    AppConstants.sfxCheer,
    volume: _calmMode ? 0.38 : 0.60,
    playbackRate: _calmMode ? 0.90 : 0.98,
  );

  /// Distinct sticker-unlock celebration.
  ///
  /// Uses the existing cheer asset at a slightly warmer rate/volume
  /// than a generic celebration. Callers sequence it after the star
  /// chime so the two rewards read as star → sticker, while speech
  /// remains completely untouched.
  Future<void> playStickerUnlock() => _playSfx(
    AppConstants.sfxCheer,
    volume: _calmMode ? 0.42 : 0.64,
    playbackRate: _calmMode ? 0.88 : 0.94,
  );

  /// Global mute toggle. Stops all audio immediately when muted.
  Future<void> setMuted(bool muted) async {
    _muted = muted;
    if (_muted) {
      await stopAll();
    } else {
      clearPendingSpeech();
    }
    notifyListeners();
  }

  /// Calm mode: softer effects volume + slower, gentler speech.
  /// Voice changes apply after any phrase already playing finishes.
  Future<void> setCalmMode(bool calmMode) async {
    _calmMode = calmMode;
    await _tts.setCalmMode(calmMode);
    notifyListeners();
  }

  @override
  void dispose() {
    unawaited(_speechQueue.stop());
    unawaited(_sfxPlayer.dispose());
    unawaited(_tts.dispose());
    super.dispose();
  }
}
