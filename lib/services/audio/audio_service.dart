import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';

import '../../models/app_settings.dart';
import '../../utils/constants.dart';
import 'tts_service.dart';

/// Central audio service for the whole app.
///
/// Two channels:
/// - **Speech** — flutter_tts (spoken English words and praise).
/// - **Effects** — local MP3 files via audioplayers (pop / star / cheer).
///
/// Interruption guard: every public play method first stops BOTH
/// players, so rapid tapping by a young child can never overlap audio
/// or cause glitches. A new request always wins cleanly.
///
/// Mute and calm mode are synced from [SettingsService] through
/// [syncFromSettings] and [setMuted]/[setCalmMode].
class AudioService extends ChangeNotifier {
  AudioService();

  final AudioPlayer _sfxPlayer = AudioPlayer();
  final TtsService _tts = TtsService();

  bool _muted = false;
  bool _calmMode = false;
  bool _ready = false;

  bool get isMuted => _muted;
  bool get isCalmMode => _calmMode;

  /// Initialise players and sync the starting state from [settings].
  Future<void> init(AppSettings settings) async {
    _muted = !settings.soundOn;
    _calmMode = settings.calmMode;
    await _tts.init();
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
  Future<void> stopAll() async {
    try {
      await _sfxPlayer.stop();
    } catch (_) {}
    await _tts.stop();
  }

  /// Speak [text] in clear, child-friendly English.
  /// Stops any sound currently playing first (interruption guard).
  Future<void> speak(String text) async {
    if (!_ready || _muted) return;
    await stopAll();
    await _tts.speak(text);
  }

  /// Play a short sound effect, stopping anything playing first.
  Future<void> _playSfx(String assetPath) async {
    if (!_ready || _muted) return;
    await stopAll();
    try {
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
  Future<void> setCalmMode(bool calmMode) async {
    _calmMode = calmMode;
    await _tts.setCalmMode(calmMode);
    notifyListeners();
  }

  @override
  void dispose() {
    _sfxPlayer.dispose();
    _tts.dispose();
    super.dispose();
  }
}
