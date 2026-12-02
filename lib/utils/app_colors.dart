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
  static const Color calmSky = Color(0xFFDCEFF5);
  static const Color calmSkyDeep = Color(0xFFB7DCE8);
  static const Color calmSunny = Color(0xFFF2D98C);
  static const Color calmCoral = Color(0xFFF2B8A0);
  static const Color calmMint = Color(0xFFBFE3CC);
  static const Color calmLavender = Color(0xFFDCD2EE);
  static const Color calmPink = Color(0xFFF6CBD8);
  static const Color calmCream = Color(0xFFFBF6EC);

  // --- High-contrast button colours ---
  // Deep warm orange for the Sticker Book button: bold white text on
  // this tone is ~5:1 contrast, so the label stays crisp for young
  // eyes (and parents) instead of washing out on bright yellow.
  static const Color stickerOrange = Color(0xFFC2410C);
  static const Color stickerOrangeCalm = Color(0xFF9A3412);
  static const Color lagoon = Color(0xFF4FB3E3); // Letter Lagoon (blue)
  static const Color woods = Color(0xFF58B368); // Word Woods (green)
  static const Color lake = Color(0xFF2EC4B6); // Listening Lake (teal)
  static const Color cove = Color(0xFF9B7EDE); // Color Cove (purple)

  static const Color lagoonCalm = Color(0xFF8FC9E2);
  static const Color woodsCalm = Color(0xFF93C9A0);
  static const Color lakeCalm = Color(0xFF8ED0C8);
  static const Color coveCalm = Color(0xFFC0AEE6);

  /// Background gradient for the home map.
  static List<Color> backgroundGradient(bool calm) {
    return calm
        ? const [calmSky, calmCream]
        : const [sky, cream];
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
      default:
        return calm ? calmSunny : sunny;
    }
  }
}
