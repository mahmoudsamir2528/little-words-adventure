import 'dart:async';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';

import '../../models/app_settings.dart';
import '../../utils/constants.dart';
import 'speech_queue.dart';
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

  bool get isMuted => _muted;
  bool get isCalmMode => _calmMode;
  bool get isSpeaking => _speechQueue.isSpeaking;

  Duration _speechTimeoutFor(String text) {
    // A generous deadlock guard only. Normal completion comes from
    // flutter_tts' future/handlers long before this expires.
    final int base = _calmMode ? 1800 : 1600;
    final int perCharacter = _calmMode ? 145 : 115;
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
    // Do not let a slow/hung platform TTS call delay first paint.
    // If init completes after this guard, TtsService becomes ready
    // then and later speech works normally.
    await _tts.init().timeout(const Duration(seconds: 2), onTimeout: () {});
    await _tts.setCalmMode(_calmMode);
    _ready = true;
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

  /// Speak [text] in clear, child-friendly English.
  ///
  /// If Finn is already speaking, [text] becomes the single pending
  /// phrase (replacing any older pending phrase) and starts only
  /// after the current phrase finishes.
  Future<void> speak(String text) {
    if (!_ready || _muted) return Future<void>.value();
    return _speechQueue.enqueue(text);
  }

  /// Speak praise/encouragement with protection from supersession.
  ///
  /// If another phrase is still playing, this waits behind it; a
  /// next-round prompt queued afterwards waits behind the praise
  /// instead of replacing it.
  Future<void> speakPraise(String text) {
    if (!_ready || _muted) return Future<void>.value();
    return _speechQueue.enqueue(text, protected: true);
  }

  /// Play a short sound effect without touching speech.
  Future<void> _playSfx(String assetPath) async {
    if (!_ready || _muted) return;
    try {
      // Replace only the previous effect on this dedicated player.
      await _sfxPlayer.stop();
      await _sfxPlayer.setVolume(_calmMode ? 0.55 : 0.9);
      await _sfxPlayer.play(AssetSource(assetPath));
    } catch (_) {
      // Missing/corrupt asset must never crash the game.
    }
  }

  /// Soft bubble pop (taps, card flips).
  Future<void> playPop() => _playSfx(AppConstants.sfxPop);

  /// Gentle star chime (earning a star).
  Future<void> playStar() => _playSfx(AppConstants.sfxStar);

  /// Soft cheerful arpeggio (celebrations, sticker unlocks).
  Future<void> playCheer() => _playSfx(AppConstants.sfxCheer);

  /// Global mute toggle. Stops all audio immediately when muted.
  Future<void> setMuted(bool muted) async {
    _muted = muted;
    if (_muted) {
      await stopAll();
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
