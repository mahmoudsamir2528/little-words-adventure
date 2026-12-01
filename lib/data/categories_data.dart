import '../models/word.dart';

/// Everyday-word categories for the Word Woods game (Step 2b).
///
/// Emoji are stand-in illustrations until real word art is added.
const List<WordCategory> wordCategories = [
  WordCategory(
    id: 'animals',
    title: 'Animals',
    emoji: '🦁',
    colorValue: 0xFF58B368,
    words: [
      Word(id: 'animal_cat', text: 'Cat', category: 'animals', emoji: '🐱'),
      Word(id: 'animal_dog', text: 'Dog', category: 'animals', emoji: '🐶'),
      Word(id: 'animal_lion', text: 'Lion', category: 'animals', emoji: '🦁'),
      Word(id: 'animal_rabbit', text: 'Rabbit', category: 'animals', emoji: '🐰'),
      Word(id: 'animal_tiger', text: 'Tiger', category: 'animals', emoji: '🐯'),
      Word(id: 'animal_whale', text: 'Whale', category: 'animals', emoji: '🐳'),
      Word(id: 'animal_fish', text: 'Fish', category: 'animals', emoji: '🐟'),
      Word(id: 'animal_pig', text: 'Pig', category: 'animals', emoji: '🐷'),
    ],
  ),
  WordCategory(
    id: 'colors',
    title: 'Colors',
    emoji: '🎨',
    colorValue: 0xFF9B7EDE,
    words: [
      Word(id: 'color_red', text: 'Red', category: 'colors', emoji: '🔴'),
      Word(id: 'color_blue', text: 'Blue', category: 'colors', emoji: '🔵'),
      Word(id: 'color_yellow', text: 'Yellow', category: 'colors', emoji: '🟡'),
      Word(id: 'color_green', text: 'Green', category: 'colors', emoji: '🟢'),
      Word(id: 'color_orange', text: 'Orange', category: 'colors', emoji: '🟠'),
      Word(id: 'color_purple', text: 'Purple', category: 'colors', emoji: '🟣'),
      Word(id: 'color_pink', text: 'Pink', category: 'colors', emoji: '🌸'),
      Word(id: 'color_brown', text: 'Brown', category: 'colors', emoji: '🤎'),
    ],
  ),
  WordCategory(
    id: 'fruits',
    title: 'Fruits',
    emoji: '🍓',
    colorValue: 0xFFFF8A65,
    words: [
      Word(id: 'fruit_apple', text: 'Apple', category: 'fruits', emoji: '🍎'),
      Word(id: 'fruit_orange', text: 'Orange', category: 'fruits', emoji: '🍊'),
      Word(id: 'fruit_grapes', text: 'Grapes', category: 'fruits', emoji: '🍇'),
      Word(id: 'fruit_banana', text: 'Banana', category: 'fruits', emoji: '🍌'),
      Word(id: 'fruit_strawberry', text: 'Strawberry', category: 'fruits', emoji: '🍓'),
      Word(id: 'fruit_mango', text: 'Mango', category: 'fruits', emoji: '🥭'),
    ],
  ),
  WordCategory(
    id: 'numbers',
    title: 'Numbers',
    emoji: '🔢',
    colorValue: 0xFF4FB3E3,
    words: [
      Word(id: 'num_1', text: 'One', category: 'numbers', emoji: '1️⃣'),
      Word(id: 'num_2', text: 'Two', category: 'numbers', emoji: '2️⃣'),
      Word(id: 'num_3', text: 'Three', category: 'numbers', emoji: '3️⃣'),
      Word(id: 'num_4', text: 'Four', category: 'numbers', emoji: '4️⃣'),
      Word(id: 'num_5', text: 'Five', category: 'numbers', emoji: '5️⃣'),
      Word(id: 'num_6', text: 'Six', category: 'numbers', emoji: '6️⃣'),
      Word(id: 'num_7', text: 'Seven', category: 'numbers', emoji: '7️⃣'),
      Word(id: 'num_8', text: 'Eight', category: 'numbers', emoji: '8️⃣'),
      Word(id: 'num_9', text: 'Nine', category: 'numbers', emoji: '9️⃣'),
      Word(id: 'num_10', text: 'Ten', category: 'numbers', emoji: '🔟'),
    ],
  ),
];
