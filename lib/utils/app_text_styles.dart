import 'package:flutter/material.dart';
import 'app_colors.dart';

/// Big, bold, friendly text styles.
///
/// A 4-year-old cannot read the UI, so text is aimed at parents and at
/// older siblings: large, high-contrast, and never small or cramped.
class AppTextStyles {
  AppTextStyles._();

  static const TextStyle appTitle = TextStyle(
    fontSize: 30,
    fontWeight: FontWeight.w900,
    color: AppColors.ink,
    letterSpacing: 0.5,
  );

  static const TextStyle heading = TextStyle(
    fontSize: 26,
    fontWeight: FontWeight.w800,
    color: AppColors.ink,
  );

  static const TextStyle islandTitle = TextStyle(
    fontSize: 22,
    fontWeight: FontWeight.w800,
    color: Colors.white,
  );

  static const TextStyle islandSubtitle = TextStyle(
    fontSize: 15,
    fontWeight: FontWeight.w600,
    color: Colors.white,
  );

  static const TextStyle body = TextStyle(
    fontSize: 18,
    fontWeight: FontWeight.w600,
    color: AppColors.ink,
  );

  static const TextStyle bodySoft = TextStyle(
    fontSize: 16,
    fontWeight: FontWeight.w600,
    color: AppColors.inkSoft,
  );

  static const TextStyle button = TextStyle(
    fontSize: 20,
    fontWeight: FontWeight.w800,
    color: Colors.white,
    // A whisper of shadow keeps bold white labels crisp on coloured
    // buttons instead of washing out at the edges.
    shadows: [
      Shadow(
        color: Color(0x40000000),
        blurRadius: 2,
        offset: Offset(0, 1),
      ),
    ],
  );

  static const TextStyle speechBubble = TextStyle(
    fontSize: 19,
    fontWeight: FontWeight.w700,
    color: AppColors.ink,
  );

  static const TextStyle caption = TextStyle(
    fontSize: 14,
    fontWeight: FontWeight.w600,
    color: AppColors.inkSoft,
  );
}
