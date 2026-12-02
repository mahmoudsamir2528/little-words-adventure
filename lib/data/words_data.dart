import '../models/word.dart';

/// The full A–Z alphabet with one friendly example word per letter.
/// Used by the ABC & Phonics Playground (Step 2b).
///
/// Matching generated word art is reused in the hero card where
/// available; emoji remain as fallbacks for every letter. Helper and
/// spoken phrasing are derived by [LetterWord] as clean
/// "D is for Dog" text for every letter.
const List<LetterWord> alphabetWords = [
  LetterWord(
    letter: 'A',
    word: 'Apple',
    emoji: '🍎',
    imageAsset: 'assets/images/words/apple.png',
  ),
  LetterWord(letter: 'B', word: 'Ball', emoji: '⚽'),
  LetterWord(
    letter: 'C',
    word: 'Cat',
    emoji: '🐱',
    imageAsset: 'assets/images/words/cat.png',
  ),
  LetterWord(
    letter: 'D',
    word: 'Dog',
    emoji: '🐶',
    imageAsset: 'assets/images/words/dog.png',
  ),
  LetterWord(letter: 'E', word: 'Egg', emoji: '🥚'),
  LetterWord(
    letter: 'F',
    word: 'Fish',
    emoji: '🐟',
    imageAsset: 'assets/images/words/fish.png',
  ),
  LetterWord(
    letter: 'G',
    word: 'Grapes',
    emoji: '🍇',
    imageAsset: 'assets/images/words/grapes.png',
  ),
  LetterWord(letter: 'H', word: 'Hat', emoji: '🎩'),
  LetterWord(letter: 'I', word: 'Ice cream', emoji: '🍦'),
  LetterWord(letter: 'J', word: 'Juice', emoji: '🧃'),
  LetterWord(letter: 'K', word: 'Kite', emoji: '🪁'),
  LetterWord(
    letter: 'L',
    word: 'Lion',
    emoji: '🦁',
    imageAsset: 'assets/images/words/lion.png',
  ),
  LetterWord(letter: 'M', word: 'Moon', emoji: '🌙'),
  LetterWord(letter: 'N', word: 'Nose', emoji: '👃'),
  LetterWord(
    letter: 'O',
    word: 'Orange',
    emoji: '🍊',
    imageAsset: 'assets/images/words/orange.png',
  ),
  LetterWord(
    letter: 'P',
    word: 'Pig',
    emoji: '🐷',
    imageAsset: 'assets/images/words/pig.png',
  ),
  LetterWord(letter: 'Q', word: 'Queen', emoji: '👸'),
  LetterWord(
    letter: 'R',
    word: 'Rabbit',
    emoji: '🐰',
    imageAsset: 'assets/images/words/rabbit.png',
  ),
  LetterWord(letter: 'S', word: 'Sun', emoji: '☀️'),
  LetterWord(
    letter: 'T',
    word: 'Tiger',
    emoji: '🐯',
    imageAsset: 'assets/images/words/tiger.png',
  ),
  LetterWord(letter: 'U', word: 'Umbrella', emoji: '☂️'),
  LetterWord(letter: 'V', word: 'Van', emoji: '🚐'),
  LetterWord(
    letter: 'W',
    word: 'Whale',
    emoji: '🐳',
    imageAsset: 'assets/images/words/whale.png',
  ),
  LetterWord(letter: 'X', word: 'Xylophone', emoji: '🎵'),
  LetterWord(letter: 'Y', word: 'Yo-yo', emoji: '🪀'),
  LetterWord(letter: 'Z', word: 'Zebra', emoji: '🦓'),
];
