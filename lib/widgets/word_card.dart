import 'package:flutter/material.dart';

import '../utils/app_text_styles.dart';
import 'illustration.dart';

/// A big tappable card showing one word (illustration + label).
///
/// Kept geometrically consistent with [WordTile]: fixed illustration
/// and label slots, exact centering, and an emoji fallback in the
/// same square if artwork cannot load.
class WordCard extends StatefulWidget {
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
  State<WordCard> createState() => _WordCardState();
}

class _WordCardState extends State<WordCard> {
  double _scale = 1.0;

  void _pressDown() => setState(() => _scale = 0.92);
  void _pressUp() => setState(() => _scale = 1.0);

  @override
  Widget build(BuildContext context) {
    final double illustrationSize = widget.size * 0.68;
    return GestureDetector(
      onTapDown: (_) => _pressDown(),
      onTapUp: (_) => _pressUp(),
      onTapCancel: _pressUp,
      onTap: widget.onTap,
      child: AnimatedScale(
        scale: _scale,
        duration: const Duration(milliseconds: 120),
        child: Container(
          width: widget.size,
          height: widget.size + 44,
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
          decoration: BoxDecoration(
            color: widget.color,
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
                    assetPath: widget.imageAsset,
                    fallbackEmoji: widget.emoji,
                    size: illustrationSize,
                    borderRadius: illustrationSize * 0.28,
                    semanticsLabel: widget.word,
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
                      widget.word,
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
      ),
    );
  }
}
