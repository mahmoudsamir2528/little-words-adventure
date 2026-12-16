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
///
/// Unlock announcements are deliberately one-time:
///
/// - [addStars] returns only genuine locked → unlocked transitions that
///   have not already been announced, and immediately records them as
///   announced. Game celebrations therefore cannot replay an old unlock
///   on a later answer, replay, rebuild, or app restart.
/// - The same transition is queued once for the Sticker Book banner.
///   [consumeStickerBookBannerIds] clears that queue when the book is
///   entered, so leaving and re-entering does not show it again.
/// - On upgrade/restart, every already-unlocked sticker is treated as
///   announced. Existing children never receive a burst of old banners.
/// - [resetProgress] clears unlocked, announced, and queued state, so a
///   sticker earned again after a parent reset is announced again.
class ProgressService extends ChangeNotifier {
  static const String _keyTotalStars = 'lwa_total_stars';
  static const String _keyStarsPrefix = 'lwa_stars_';
  static const String _keyStickers = 'lwa_stickers_unlocked';
  static const String _keyStickersAnnounced = 'lwa_stickers_announced';

  SharedPreferences? _prefs;

  int _totalStars = 0;
  final Map<String, GameProgress> _byGame = {};
  final Set<String> _unlockedStickers = {};
  final Set<String> _announcedStickers = {};
  final List<String> _pendingStickerBookBannerIds = <String>[];

  int get totalStars => _totalStars;
  Set<String> get unlockedStickers => Set.unmodifiable(_unlockedStickers);

  /// Sticker IDs whose one-time Sticker Book banner has not yet been
  /// consumed in this session. This is intentionally not persisted:
  /// restarting the app must not re-announce an already-unlocked sticker.
  List<String> get pendingStickerBookBannerIds =>
      List.unmodifiable(_pendingStickerBookBannerIds);

  /// The most recent sticker queued for the one-time Sticker Book
  /// banner, or null when there is nothing new to announce there.
  String? get lastUnlockedStickerId => _pendingStickerBookBannerIds.isEmpty
      ? null
      : _pendingStickerBookBannerIds.last;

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
      AppConstants.gameNumbers,
    ]) {
      _byGame[gameId] = GameProgress(
        gameId: gameId,
        stars: _prefs!.getInt('$_keyStarsPrefix$gameId') ?? 0,
      );
    }

    _unlockedStickers
      ..clear()
      ..addAll(_prefs!.getStringList(_keyStickers) ?? <String>[]);
    _announcedStickers
      ..clear()
      ..addAll(_prefs!.getStringList(_keyStickersAnnounced) ?? <String>[])
      // Migration/restart guard: stickers unlocked by an older build (or
      // before an app restart) have already had their moment. Marking
      // them announced here prevents old-unlock banners and sounds.
      ..addAll(_unlockedStickers);
    _pendingStickerBookBannerIds.clear();
    await _prefs!.setStringList(
      _keyStickersAnnounced,
      _announcedStickers.toList(),
    );
    notifyListeners();
  }

  /// Award [count] stars for [gameId] and unlock any stickers earned.
  ///
  /// Returns only sticker IDs that transitioned from locked to unlocked
  /// in this call and had not already been announced. Callers may show
  /// the celebration notice and play the unlock sound only for this
  /// returned list; an empty list means no new-sticker announcement.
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
      final bool crossesThreshold = _totalStars >= sticker.starsRequired;
      final bool wasLocked = !_unlockedStickers.contains(sticker.id);
      if (!crossesThreshold || !wasLocked) continue;

      _unlockedStickers.add(sticker.id);
      if (_announcedStickers.add(sticker.id)) {
        newlyUnlocked.add(sticker.id);
        if (!_pendingStickerBookBannerIds.contains(sticker.id)) {
          _pendingStickerBookBannerIds.add(sticker.id);
        }
      }
    }

    await _prefs?.setInt(_keyTotalStars, _totalStars);
    await _prefs?.setInt('$_keyStarsPrefix$gameId', updated.stars);
    await _prefs?.setStringList(_keyStickers, _unlockedStickers.toList());
    await _prefs?.setStringList(
      _keyStickersAnnounced,
      _announcedStickers.toList(),
    );
    notifyListeners();
    return newlyUnlocked;
  }

  /// Claim the queued Sticker Book banner IDs exactly once.
  ///
  /// The Sticker Book calls this when it is entered and keeps the
  /// returned IDs in its own state for that visit. Rebuilding or
  /// re-entering the book returns an empty list thereafter.
  List<String> consumeStickerBookBannerIds() {
    if (_pendingStickerBookBannerIds.isEmpty) return const <String>[];
    final List<String> claimed = List<String>.of(_pendingStickerBookBannerIds);
    _pendingStickerBookBannerIds.clear();
    return claimed;
  }

  /// Clear all progress (parent action, confirmed in the UI).
  Future<void> resetProgress() async {
    _totalStars = 0;
    _byGame.clear();
    _unlockedStickers.clear();
    _announcedStickers.clear();
    _pendingStickerBookBannerIds.clear();
    await _prefs?.setInt(_keyTotalStars, 0);
    for (final gameId in <String>[
      AppConstants.gameAbc,
      AppConstants.gameWords,
      AppConstants.gameListen,
      AppConstants.gameDiscovery,
      AppConstants.gameNumbers,
    ]) {
      await _prefs?.remove('$_keyStarsPrefix$gameId');
    }
    await _prefs?.remove(_keyStickers);
    await _prefs?.remove(_keyStickersAnnounced);
    notifyListeners();
  }
}
