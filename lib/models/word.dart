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
    required this.soundText,
    required this.emoji,
    this.imageAsset,
  });

  /// The letter, e.g. "A".
  final String letter;

  /// Example word, e.g. "Apple".
  final String word;

  /// Spoken letter-sound cue, e.g. "Ah, ah." for A/Apple.
  ///
  /// This is speech-only and deliberately not shown as child-facing
  /// text. It uses a natural repeated syllable that TTS can pronounce
  /// without IPA, slashes, or awkward spellings such as "duh".
  final String soundText;

  /// Clean helper text shown beside the speaker cue, e.g.
  /// "D is for Dog". This deliberately avoids IPA, slashes, and
  /// awkward isolated sound spellings; the initial sound is taught
  /// naturally through the example word itself.
  String get helperText => '$letter is for $word';

  /// Ordered Letter Lagoon learning sequence:
  /// letter sound -> letter name -> example word.
  List<String> get sequenceSegments => <String>[
    soundText,
    '$letter.',
    '$word.',
  ];

  /// The full sequence as one readable phrase, kept for tests/docs.
  /// Playback uses [sequenceSegments] so each stage can finish, pause,
  /// and highlight separately instead of being rushed together.
  String get spokenPhrase => sequenceSegments.join(' ');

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
