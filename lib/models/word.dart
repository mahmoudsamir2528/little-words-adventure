/// A single learnable word (used by the Everyday Words World and
/// Listen & Tap games in Steps 2b/2c).
class Word {
  const Word({
    required this.id,
    required this.text,
    required this.category,
    required this.emoji,
    this.imageAsset,
  });

  /// Unique id, e.g. "animal_cat".
  final String id;

  /// The English word, e.g. "Cat".
  final String text;

  /// Category id, e.g. "animals".
  final String category;

  /// Emoji fallback if the illustration asset cannot load.
  final String emoji;

  /// Cohesive generated illustration asset, when available.
  final String? imageAsset;
}

/// One letter of the alphabet with its example word (ABC Playground).
class LetterWord {
  const LetterWord({
    required this.letter,
    required this.word,
    required this.phonics,
    required this.emoji,
    this.imageAsset,
  });

  /// The letter, e.g. "A".
  final String letter;

  /// Example word, e.g. "Apple".
  final String word;

  /// Kid-friendly sound spelling, e.g. "ah as in apple".
  /// Deliberately contains no IPA/slash notation.
  final String phonics;

  /// Emoji fallback if the illustration asset cannot load.
  final String emoji;

  /// Cohesive generated illustration asset, when available.
  final String? imageAsset;
}

/// A category of everyday words (Animals, Colors, Fruits, Numbers).
class WordCategory {
  const WordCategory({
    required this.id,
    required this.title,
    required this.emoji,
    required this.colorValue,
    required this.words,
    this.imageAsset,
  });

  final String id;
  final String title;
  final String emoji;

  /// ARGB colour value for the category card.
  final int colorValue;

  final List<Word> words;

  /// Optional category badge illustration; [emoji] is the fallback.
  final String? imageAsset;
}
