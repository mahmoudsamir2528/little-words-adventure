import 'package:flutter/material.dart';

import '../utils/app_text_styles.dart';

/// A big tappable card showing one word (emoji illustration + label).
///
/// Used by the word games in Steps 2b/2c. Tapping gives a gentle
/// squash-and-release bounce. The illustration is an emoji for now;
/// [imageAsset] replaces it when real word art is added.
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
            children: [
              if (widget.imageAsset != null)
                ClipRRect(
                  borderRadius: BorderRadius.circular(16),
                  child: Image.asset(
                    widget.imageAsset!,
                    width: widget.size * 0.6,
                    height: widget.size * 0.6,
                    fit: BoxFit.cover,
                    errorBuilder: (context, error, stackTrace) => Text(
                      widget.emoji,
                      style: TextStyle(fontSize: widget.size * 0.45),
                    ),
                  ),
                )
              else
                Text(
                  widget.emoji,
                  style: TextStyle(fontSize: widget.size * 0.5),
                ),
              const SizedBox(height: 6),
              Text(
                widget.word,
                style: AppTextStyles.body,
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
