import 'package:flutter/material.dart';

import '../utils/app_text_styles.dart';
import 'illustration.dart';
import 'pressable_scale.dart';

/// A big tappable card showing one word (illustration + label).
///
/// Kept geometrically consistent with [WordTile]: fixed illustration
/// and label slots, exact centering, and an emoji fallback in the
/// same square if artwork cannot load.
class WordCard extends StatelessWidget {
  const WordCard({
    super.key,
    required this.word,
    required this.emoji,
    required this.onTap,
    this.imageAsset,
    this.color = const Color(0xFFFFFFFF),
    this.size = 120,
  });

  final String word;
  final String emoji;
  final VoidCallback onTap;
  final String? imageAsset;
  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) {
    final double illustrationSize = size * 0.68;
    return PressableScale(
      onTap: onTap,
      semanticsLabel: word,
      child: Container(
        width: size,
        height: size + 44,
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(28),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.10),
              blurRadius: 12,
              offset: const Offset(0, 5),
            ),
          ],
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SizedBox(
              height: illustrationSize,
              child: Center(
                child: SoftIllustration(
                  assetPath: imageAsset,
                  fallbackEmoji: emoji,
                  size: illustrationSize,
                  borderRadius: illustrationSize * 0.28,
                  semanticsLabel: word,
                ),
              ),
            ),
            const SizedBox(height: 6),
            SizedBox(
              height: 28,
              child: Center(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.center,
                  child: Text(
                    word,
                    style: AppTextStyles.body.copyWith(height: 1.0),
                    textAlign: TextAlign.center,
                    maxLines: 1,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
