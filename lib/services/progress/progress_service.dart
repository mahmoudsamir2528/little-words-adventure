import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../data/stickers_data.dart';
import '../../models/game_progress.dart';
import '../../utils/constants.dart';

/// Persists the child's progress locally (stars + stickers).
///
/// Everything stays on the device — no accounts, no cloud, no analytics.
/// Stickers unlock automatically when the total star count reaches the
/// threshold defined in [allStickers].
class ProgressService extends ChangeNotifier {
  static const String _keyTotalStars = 'lwa_total_stars';
  static const String _keyStarsPrefix = 'lwa_stars_';
  static const String _keyStickers = 'lwa_stickers_unlocked';

  SharedPreferences? _prefs;

  int _totalStars = 0;
  final Map<String, GameProgress> _byGame = {};
  final Set<String> _unlockedStickers = {};

  /// The sticker unlocked most recently, in this session only (not
  /// persisted). The Sticker Book highlights it with a "NEW!" badge
  /// so the child sees what they just earned.
  String? _lastUnlockedStickerId;
  String? get lastUnlockedStickerId => _lastUnlockedStickerId;

  int get totalStars => _totalStars;
  Set<String> get unlockedStickers => Set.unmodifiable(_unlockedStickers);

  GameProgress progressFor(String gameId) {
    return _byGame[gameId] ??
        GameProgress(gameId: gameId, stars: 0, completedActivities: 0);
  }

  bool isStickerUnlocked(String stickerId) {
    return _unlockedStickers.contains(stickerId);
  }

  /// Load persisted progress (defaults: zero stars, no stickers).
  Future<void> init() async {
    _prefs = await SharedPreferences.getInstance();
    _totalStars = _prefs!.getInt(_keyTotalStars) ?? 0;
    for (final gameId in <String>[
      AppConstants.gameAbc,
      AppConstants.gameWords,
      AppConstants.gameListen,
      AppConstants.gameDiscovery,
    ]) {
      _byGame[gameId] = GameProgress(
        gameId: gameId,
        stars: _prefs!.getInt('$_keyStarsPrefix$gameId') ?? 0,
      );
    }
    _unlockedStickers
        .addAll(_prefs!.getStringList(_keyStickers) ?? <String>[]);
    notifyListeners();
  }

  /// Award [count] stars for [gameId] and unlock any stickers earned.
  /// Returns the list of newly unlocked sticker ids.
  Future<List<String>> addStars(String gameId, {int count = 1}) async {
    final GameProgress current = progressFor(gameId);
    final GameProgress updated = current.copyWith(
      stars: current.stars + count,
      completedActivities: current.completedActivities + 1,
    );
    _byGame[gameId] = updated;
    _totalStars += count;

    final List<String> newlyUnlocked = <String>[];
    for (final sticker in allStickers) {
      if (_totalStars >= sticker.starsRequired &&
          !_unlockedStickers.contains(sticker.id)) {
        _unlockedStickers.add(sticker.id);
        newlyUnlocked.add(sticker.id);
      }
    }
    if (newlyUnlocked.isNotEmpty) {
      _lastUnlockedStickerId = newlyUnlocked.last;
    }

    await _prefs?.setInt(_keyTotalStars, _totalStars);
    await _prefs?.setInt('$_keyStarsPrefix$gameId', updated.stars);
    await _prefs?.setStringList(_keyStickers, _unlockedStickers.toList());
    notifyListeners();
    return newlyUnlocked;
  }

  /// Clear all progress (parent action, confirmed in the UI).
  Future<void> resetProgress() async {
    _totalStars = 0;
    _byGame.clear();
    _unlockedStickers.clear();
    _lastUnlockedStickerId = null;
    await _prefs?.setInt(_keyTotalStars, 0);
    for (final gameId in <String>[
      AppConstants.gameAbc,
      AppConstants.gameWords,
      AppConstants.gameListen,
      AppConstants.gameDiscovery,
    ]) {
      await _prefs?.remove('$_keyStarsPrefix$gameId');
    }
    await _prefs?.remove(_keyStickers);
    notifyListeners();
  }
}
