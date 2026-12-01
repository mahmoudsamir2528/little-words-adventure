import '../models/sticker.dart';

/// Stickers for the Sticker Book.
///
/// A sticker unlocks automatically once the child has earned the
/// required number of total stars across all games.
const List<Sticker> allStickers = [
  Sticker(
    id: 'sun',
    name: 'Sunny Sun',
    emoji: '☀️',
    description: 'Your very first sticker! Keep playing!',
    starsRequired: 1,
  ),
  Sticker(
    id: 'rainbow',
    name: 'Rainbow',
    emoji: '🌈',
    description: 'Wow! 5 stars already!',
    starsRequired: 5,
  ),
  Sticker(
    id: 'starfish',
    name: 'Starfish',
    emoji: '⭐',
    description: 'A star for a star player!',
    starsRequired: 10,
  ),
  Sticker(
    id: 'rocket',
    name: 'Rocket',
    emoji: '🚀',
    description: 'Blast off! 20 stars!',
    starsRequired: 20,
  ),
  Sticker(
    id: 'crown',
    name: 'Word Crown',
    emoji: '👑',
    description: 'The Word Champion crown!',
    starsRequired: 30,
  ),
  Sticker(
    id: 'heart',
    name: 'Big Heart',
    emoji: '💛',
    description: 'Finn loves playing with you!',
    starsRequired: 50,
  ),
];
