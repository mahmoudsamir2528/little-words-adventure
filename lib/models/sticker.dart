/// A collectible sticker in the Sticker Book.
///
/// Stickers unlock automatically when the child reaches the required
/// total star count. No purchases, no downloads — everything is local.
class Sticker {
  const Sticker({
    required this.id,
    required this.name,
    required this.emoji,
    required this.description,
    required this.starsRequired,
    this.imageAsset,
  });

  final String id;
  final String name;
  final String emoji;
  final String description;

  /// Cohesive generated sticker art; [emoji] is the fallback.
  final String? imageAsset;

  /// Total stars needed to unlock this sticker.
  final int starsRequired;
}
