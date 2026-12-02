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
    phonics: 'ah as in apple',
    emoji: '🍎',
    imageAsset: 'assets/images/words/apple.png',
  ),
  LetterWord(letter: 'B', word: 'Ball', phonics: 'buh as in ball', emoji: '⚽'),
  LetterWord(
    letter: 'C',
    word: 'Cat',
    phonics: 'kuh as in cat',
    emoji: '🐱',
    imageAsset: 'assets/images/words/cat.png',
  ),
  LetterWord(
    letter: 'D',
    word: 'Dog',
    phonics: 'duh as in dog',
    emoji: '🐶',
    imageAsset: 'assets/images/words/dog.png',
  ),
  LetterWord(letter: 'E', word: 'Egg', phonics: 'eh as in egg', emoji: '🥚'),
  LetterWord(
    letter: 'F',
    word: 'Fish',
    phonics: 'fff as in fish',
    emoji: '🐟',
    imageAsset: 'assets/images/words/fish.png',
  ),
  LetterWord(
    letter: 'G',
    word: 'Grapes',
    phonics: 'guh as in grapes',
    emoji: '🍇',
    imageAsset: 'assets/images/words/grapes.png',
  ),
  LetterWord(letter: 'H', word: 'Hat', phonics: 'huh as in hat', emoji: '🎩'),
  LetterWord(
    letter: 'I',
    word: 'Ice cream',
    phonics: 'ih as in ice',
    emoji: '🍦',
  ),
  LetterWord(
    letter: 'J',
    word: 'Juice',
    phonics: 'juh as in juice',
    emoji: '🧃',
  ),
  LetterWord(letter: 'K', word: 'Kite', phonics: 'kuh as in kite', emoji: '🪁'),
  LetterWord(
    letter: 'L',
    word: 'Lion',
    phonics: 'lll as in lion',
    emoji: '🦁',
    imageAsset: 'assets/images/words/lion.png',
  ),
  LetterWord(letter: 'M', word: 'Moon', phonics: 'mmm as in moon', emoji: '🌙'),
  LetterWord(letter: 'N', word: 'Nose', phonics: 'nnn as in nose', emoji: '👃'),
  LetterWord(
    letter: 'O',
    word: 'Orange',
    phonics: 'oh as in orange',
    emoji: '🍊',
    imageAsset: 'assets/images/words/orange.png',
  ),
  LetterWord(
    letter: 'P',
    word: 'Pig',
    phonics: 'puh as in pig',
    emoji: '🐷',
    imageAsset: 'assets/images/words/pig.png',
  ),
  LetterWord(
    letter: 'Q',
    word: 'Queen',
    phonics: 'kwuh as in queen',
    emoji: '👸',
  ),
  LetterWord(
    letter: 'R',
    word: 'Rabbit',
    phonics: 'rrr as in rabbit',
    emoji: '🐰',
    imageAsset: 'assets/images/words/rabbit.png',
  ),
  LetterWord(letter: 'S', word: 'Sun', phonics: 'sss as in sun', emoji: '☀️'),
  LetterWord(
    letter: 'T',
    word: 'Tiger',
    phonics: 'tuh as in tiger',
    emoji: '🐯',
    imageAsset: 'assets/images/words/tiger.png',
  ),
  LetterWord(
    letter: 'U',
    word: 'Umbrella',
    phonics: 'uh as in umbrella',
    emoji: '☂️',
  ),
  LetterWord(letter: 'V', word: 'Van', phonics: 'vvv as in van', emoji: '🚐'),
  LetterWord(
    letter: 'W',
    word: 'Whale',
    phonics: 'wuh as in whale',
    emoji: '🐳',
    imageAsset: 'assets/images/words/whale.png',
  ),
  LetterWord(
    letter: 'X',
    word: 'Xylophone',
    phonics: 'ks as in xylophone',
    emoji: '🎵',
  ),
  LetterWord(
    letter: 'Y',
    word: 'Yo-yo',
    phonics: 'yuh as in yo-yo',
    emoji: '🪀',
  ),
  LetterWord(
    letter: 'Z',
    word: 'Zebra',
    phonics: 'zzz as in zebra',
    emoji: '🦓',
  ),
];
