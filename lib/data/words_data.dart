import '../models/word.dart';

/// The full A–Z alphabet with one friendly example word per letter.
/// Used by the ABC & Phonics Playground (Step 2b).
///
/// Matching generated word art is reused in the hero card where
/// available; emoji remain as fallbacks for every letter.
const List<LetterWord> alphabetWords = [
  LetterWord(
    letter: 'A',
    word: 'Apple',
    phonics: '/a/ as in apple',
    emoji: '🍎',
    imageAsset: 'assets/images/words/apple.png',
  ),
  LetterWord(letter: 'B', word: 'Ball', phonics: '/b/ as in ball', emoji: '⚽'),
  LetterWord(
    letter: 'C',
    word: 'Cat',
    phonics: '/c/ as in cat',
    emoji: '🐱',
    imageAsset: 'assets/images/words/cat.png',
  ),
  LetterWord(
    letter: 'D',
    word: 'Dog',
    phonics: '/d/ as in dog',
    emoji: '🐶',
    imageAsset: 'assets/images/words/dog.png',
  ),
  LetterWord(letter: 'E', word: 'Egg', phonics: '/e/ as in egg', emoji: '🥚'),
  LetterWord(
    letter: 'F',
    word: 'Fish',
    phonics: '/f/ as in fish',
    emoji: '🐟',
    imageAsset: 'assets/images/words/fish.png',
  ),
  LetterWord(
    letter: 'G',
    word: 'Grapes',
    phonics: '/g/ as in grapes',
    emoji: '🍇',
    imageAsset: 'assets/images/words/grapes.png',
  ),
  LetterWord(letter: 'H', word: 'Hat', phonics: '/h/ as in hat', emoji: '🎩'),
  LetterWord(
    letter: 'I',
    word: 'Ice cream',
    phonics: '/i/ as in ice',
    emoji: '🍦',
  ),
  LetterWord(
    letter: 'J',
    word: 'Juice',
    phonics: '/j/ as in juice',
    emoji: '🧃',
  ),
  LetterWord(letter: 'K', word: 'Kite', phonics: '/k/ as in kite', emoji: '🪁'),
  LetterWord(
    letter: 'L',
    word: 'Lion',
    phonics: '/l/ as in lion',
    emoji: '🦁',
    imageAsset: 'assets/images/words/lion.png',
  ),
  LetterWord(letter: 'M', word: 'Moon', phonics: '/m/ as in moon', emoji: '🌙'),
  LetterWord(letter: 'N', word: 'Nose', phonics: '/n/ as in nose', emoji: '👃'),
  LetterWord(
    letter: 'O',
    word: 'Orange',
    phonics: '/o/ as in orange',
    emoji: '🍊',
    imageAsset: 'assets/images/words/orange.png',
  ),
  LetterWord(
    letter: 'P',
    word: 'Pig',
    phonics: '/p/ as in pig',
    emoji: '🐷',
    imageAsset: 'assets/images/words/pig.png',
  ),
  LetterWord(
    letter: 'Q',
    word: 'Queen',
    phonics: '/q/ as in queen',
    emoji: '👸',
  ),
  LetterWord(
    letter: 'R',
    word: 'Rabbit',
    phonics: '/r/ as in rabbit',
    emoji: '🐰',
    imageAsset: 'assets/images/words/rabbit.png',
  ),
  LetterWord(letter: 'S', word: 'Sun', phonics: '/s/ as in sun', emoji: '☀️'),
  LetterWord(
    letter: 'T',
    word: 'Tiger',
    phonics: '/t/ as in tiger',
    emoji: '🐯',
    imageAsset: 'assets/images/words/tiger.png',
  ),
  LetterWord(
    letter: 'U',
    word: 'Umbrella',
    phonics: '/u/ as in umbrella',
    emoji: '☂️',
  ),
  LetterWord(letter: 'V', word: 'Van', phonics: '/v/ as in van', emoji: '🚐'),
  LetterWord(
    letter: 'W',
    word: 'Whale',
    phonics: '/w/ as in whale',
    emoji: '🐳',
    imageAsset: 'assets/images/words/whale.png',
  ),
  LetterWord(
    letter: 'X',
    word: 'Xylophone',
    phonics: '/x/ as in xylophone',
    emoji: '🎵',
  ),
  LetterWord(
    letter: 'Y',
    word: 'Yo-yo',
    phonics: '/y/ as in yo-yo',
    emoji: '🪀',
  ),
  LetterWord(
    letter: 'Z',
    word: 'Zebra',
    phonics: '/z/ as in zebra',
    emoji: '🦓',
  ),
];
