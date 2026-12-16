import 'package:flutter/material.dart';

/// Soft, cheerful palette for Little Words Adventure.
///
/// Calm mode uses the softer variants (lower saturation, lighter tones)
/// so the screen stays gentle on young eyes.
class AppColors {
  AppColors._();

  // --- Cheerful (default) palette ---
  static const Color sky = Color(0xFFBFE6F5);
  static const Color skyDeep = Color(0xFF7FC8E8);
  static const Color grass = Color(0xFF9BD9A8);
  static const Color sunny = Color(0xFFFFD93D);
  static const Color coral = Color(0xFFFF8A65);
  static const Color mint = Color(0xFF7ED6A5);
  static const Color lavender = Color(0xFFC3A6E8);
  static const Color pink = Color(0xFFFFB3C7);
  static const Color cream = Color(0xFFFFF8E7);
  static const Color cardWhite = Color(0xFFFFFFFF);
  static const Color ink = Color(0xFF4A3226);
  static const Color inkSoft = Color(0xFF7A5C4E);

  // --- Calm-mode palette (softer, lower saturation) ---
  static const Color calmSky = Color(0xFFE3F1F4);
  static const Color calmSkyDeep = Color(0xFFC4DEE7);
  static const Color calmSunny = Color(0xFFF4DEA6);
  static const Color calmCoral = Color(0xFFF3C4B2);
  static const Color calmMint = Color(0xFFCBE8D4);
  static const Color calmLavender = Color(0xFFE2DAF0);
  static const Color calmPink = Color(0xFFF7D5DE);
  static const Color calmCream = Color(0xFFFAF5EA);

  // --- High-contrast button colours ---
  // Deep warm orange for the Sticker Book button: bold white text on
  // this tone is ~5:1 contrast, so the label stays crisp for young
  // eyes (and parents) instead of washing out on bright yellow.
  static const Color stickerOrange = Color(0xFFC2410C);
  static const Color stickerOrangeCalm = Color(0xFFA44A24);
  static const Color lagoon = Color(0xFF4FB3E3); // Letter Lagoon (blue)
  static const Color woods = Color(0xFF58B368); // Word Woods (green)
  static const Color lake = Color(0xFF2EC4B6); // Listening Lake (teal)
  static const Color cove = Color(0xFF9B7EDE); // Color Cove (purple)
  static const Color numbers = Color(0xFFFF9F43); // Numbers Island (orange)

  static const Color lagoonCalm = Color(0xFF7FB8D2);
  static const Color woodsCalm = Color(0xFF86B993);
  static const Color lakeCalm = Color(0xFF76BDB4);
  static const Color coveCalm = Color(0xFFA894CC);
  static const Color numbersCalm = Color(0xFFF2C094);

  /// Warm card surface. Calm Mode is visibly softer than plain white
  /// while keeping dark text at full contrast.
  static Color card(bool calm) => calm ? const Color(0xFFFFFAF0) : cardWhite;

  /// Slightly deeper soft surface for locked/secondary states.
  static Color softSurface(bool calm) =>
      calm ? const Color(0xFFF1E7D6) : const Color(0xFFF1F1F1);

  /// Star/reward gold. Calm Mode softens it without making the reward
  /// disappear against cream/white.
  static Color star(bool calm) =>
      calm ? const Color(0xFFEDBE62) : const Color(0xFFFFB300);

  /// Pastel-ise a saturated accent for Calm Mode by blending it
  /// toward calm cream. Semantic colours (the actual red/blue/etc.
  /// being taught) should not be passed through this helper.
  static Color calmify(Color color, bool calm, {double amount = 0.42}) {
    if (!calm) return color;
    return Color.lerp(color, calmCream, amount) ?? color;
  }

  /// A readable deep companion for gradients/app bars/buttons. Calm
  /// accents start softer, so they are deepened a little more to keep
  /// white labels legible.
  static Color deep(Color color, bool calm) {
    return Color.lerp(color, Colors.black, calm ? 0.30 : 0.18) ?? color;
  }

  /// Background gradient for the home map.
  static List<Color> backgroundGradient(bool calm) {
    return calm ? const [calmSky, calmCream] : const [sky, cream];
  }

  /// Island colour, calm-aware.
  static Color islandColor(String gameId, bool calm) {
    switch (gameId) {
      case 'abc':
        return calm ? lagoonCalm : lagoon;
      case 'words':
        return calm ? woodsCalm : woods;
      case 'listen':
        return calm ? lakeCalm : lake;
      case 'discovery':
        return calm ? coveCalm : cove;
      case 'numbers':
        return calm ? numbersCalm : numbers;
      default:
        return calm ? calmSunny : sunny;
    }
  }
}
