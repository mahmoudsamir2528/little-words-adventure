import '../models/word.dart';

/// The full A–Z alphabet with one friendly example word per letter.
/// Used by the ABC & Phonics Playground (Step 2b).
///
/// Matching generated word art is reused in the hero card where
/// available; emoji remain as fallbacks for every letter. Visible
/// helper text stays clean ("D is for Dog"). Each entry also carries
/// a speech-only [LetterWord.soundText] for the staged
/// sound -> letter -> example-word sequence. Ambiguous examples are
/// intentional: hard C/G, long I in Ice cream, Q as "kwa", and X as
/// the initial "z" sound in Xylophone.
const List<LetterWord> alphabetWords = [
  LetterWord(
    letter: 'A',
    word: 'Apple',
    soundText: 'Ah, ah.',
    emoji: '🍎',
    imageAsset: 'assets/images/words/apple.png',
  ),
  LetterWord(letter: 'B', word: 'Ball', soundText: 'Ba, ba.', emoji: '⚽'),
  LetterWord(
    letter: 'C',
    word: 'Cat',
    soundText: 'Ka, ka.',
    emoji: '🐱',
    imageAsset: 'assets/images/words/cat.png',
  ),
  LetterWord(
    letter: 'D',
    word: 'Dog',
    soundText: 'Da, da.',
    emoji: '🐶',
    imageAsset: 'assets/images/words/dog.png',
  ),
  LetterWord(letter: 'E', word: 'Egg', soundText: 'Eh, eh.', emoji: '🥚'),
  LetterWord(
    letter: 'F',
    word: 'Fish',
    soundText: 'Fa, fa.',
    emoji: '🐟',
    imageAsset: 'assets/images/words/fish.png',
  ),
  LetterWord(
    letter: 'G',
    word: 'Grapes',
    soundText: 'Ga, ga.',
    emoji: '🍇',
    imageAsset: 'assets/images/words/grapes.png',
  ),
  LetterWord(letter: 'H', word: 'Hat', soundText: 'Ha, ha.', emoji: '🎩'),
  LetterWord(
    letter: 'I',
    word: 'Ice cream',
    soundText: 'Eye, eye.',
    emoji: '🍦',
  ),
  LetterWord(letter: 'J', word: 'Juice', soundText: 'Ja, ja.', emoji: '🧃'),
  LetterWord(letter: 'K', word: 'Kite', soundText: 'Ka, ka.', emoji: '🪁'),
  LetterWord(
    letter: 'L',
    word: 'Lion',
    soundText: 'La, la.',
    emoji: '🦁',
    imageAsset: 'assets/images/words/lion.png',
  ),
  LetterWord(letter: 'M', word: 'Moon', soundText: 'Ma, ma.', emoji: '🌙'),
  LetterWord(letter: 'N', word: 'Nose', soundText: 'Na, na.', emoji: '👃'),
  LetterWord(
    letter: 'O',
    word: 'Orange',
    soundText: 'Or, or.',
    emoji: '🍊',
    imageAsset: 'assets/images/words/orange.png',
  ),
  LetterWord(
    letter: 'P',
    word: 'Pig',
    soundText: 'Pa, pa.',
    emoji: '🐷',
    imageAsset: 'assets/images/words/pig.png',
  ),
  LetterWord(letter: 'Q', word: 'Queen', soundText: 'Kwa, kwa.', emoji: '👸'),
  LetterWord(
    letter: 'R',
    word: 'Rabbit',
    soundText: 'Ra, ra.',
    emoji: '🐰',
    imageAsset: 'assets/images/words/rabbit.png',
  ),
  LetterWord(letter: 'S', word: 'Sun', soundText: 'Sa, sa.', emoji: '☀️'),
  LetterWord(
    letter: 'T',
    word: 'Tiger',
    soundText: 'Ta, ta.',
    emoji: '🐯',
    imageAsset: 'assets/images/words/tiger.png',
  ),
  LetterWord(letter: 'U', word: 'Umbrella', soundText: 'Uh, uh.', emoji: '☂️'),
  LetterWord(letter: 'V', word: 'Van', soundText: 'Va, va.', emoji: '🚐'),
  LetterWord(
    letter: 'W',
    word: 'Whale',
    soundText: 'Wa, wa.',
    emoji: '🐳',
    imageAsset: 'assets/images/words/whale.png',
  ),
  LetterWord(letter: 'X', word: 'Xylophone', soundText: 'Za, za.', emoji: '🎵'),
  LetterWord(letter: 'Y', word: 'Yo-yo', soundText: 'Ya, ya.', emoji: '🪀'),
  LetterWord(letter: 'Z', word: 'Zebra', soundText: 'Za, za.', emoji: '🦓'),
];
