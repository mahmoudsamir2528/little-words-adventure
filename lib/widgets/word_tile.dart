import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../models/word.dart';
import '../utils/app_colors.dart';
import '../utils/app_text_styles.dart';
import 'illustration.dart';

/// Real colours for the colour words, so the child sees the actual
/// colour instead of a coloured-dot emoji.
const Map<String, Color> _colorSwatches = <String, Color>{
  'Red': Color(0xFFE53935),
  'Blue': Color(0xFF1E88E5),
  'Yellow': Color(0xFFFDD835),
  'Green': Color(0xFF43A047),
  'Orange': Color(0xFFFB8C00),
  'Purple': Color(0xFF8E24AA),
  'Pink': Color(0xFFEC407A),
  'Brown': Color(0xFF8D6E63),
};

/// One big tappable word card (shared by Word Woods and Listening Lake).
///
/// The illustration depends on the category: a friendly numeral badge
/// for numbers, a glossy real-colour circle for colours, and cohesive
/// generated artwork (with emoji fallback) for animals and fruits.
/// [wiggleKey] > 0 makes the card do a gentle hint wiggle.
class WordTile extends StatefulWidget {
  const WordTile({
    super.key,
    required this.word,
    required this.categoryId,
    required this.color,
    required this.onTap,
    this.visited = false,
    this.wiggleKey = 0,
  });

  final Word word;
  final String categoryId;
  final Color color;
  final VoidCallback onTap;
  final bool visited;
  final int wiggleKey;

  @override
  State<WordTile> createState() => _WordTileState();
}

class _WordTileState extends State<WordTile> {
  double _scale = 1.0;

  Widget _illustration() {
    if (widget.categoryId == 'numbers') {
      final String digit = widget.word.id.split('_').last;
      return Container(
        width: 84,
        height: 84,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: AppColors.cream,
          shape: BoxShape.circle,
          border: Border.all(color: Colors.white, width: 4),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.10),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Text(
          digit,
          style: TextStyle(
            fontSize: digit.length > 1 ? 52 : 64,
            fontWeight: FontWeight.w900,
            color: Color.lerp(widget.color, Colors.black, 0.22) ?? widget.color,
            height: 1.0,
          ),
        ),
      );
    }
    if (widget.categoryId == 'colors') {
      final Color swatch = _colorSwatches[widget.word.text] ?? widget.color;
      return Container(
        width: 84,
        height: 84,
        decoration: BoxDecoration(
          color: swatch,
          shape: BoxShape.circle,
          border: Border.all(color: Colors.white, width: 4),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.14),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Stack(
          children: [
            Positioned(
              left: 15,
              top: 12,
              child: Container(
                width: 24,
                height: 15,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.42),
                  borderRadius: BorderRadius.circular(999),
                ),
              ),
            ),
            Positioned.fill(
              child: Container(
                margin: const EdgeInsets.all(7),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: AppColors.ink.withValues(alpha: 0.10),
                    width: 2,
                  ),
                ),
              ),
            ),
          ],
        ),
      );
    }
    return SoftIllustration(
      assetPath: widget.word.imageAsset,
      fallbackEmoji: widget.word.emoji,
      size: 92,
      borderRadius: 26,
      semanticsLabel: widget.word.text,
    );
  }

  @override
  Widget build(BuildContext context) {
    final Widget card = Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(28),
        border: widget.visited
            ? Border.all(color: widget.color.withValues(alpha: 0.7), width: 3)
            : null,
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
          _illustration(),
          const SizedBox(height: 10),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8),
            child: Text(
              widget.word.text,
              style: AppTextStyles.body,
              textAlign: TextAlign.center,
            ),
          ),
          if (widget.visited)
            const Padding(
              padding: EdgeInsets.only(top: 4),
              child: Icon(
                Icons.check_circle_rounded,
                size: 20,
                color: Color(0xFF58B368),
              ),
            ),
        ],
      ),
    );

    final Widget wiggled = widget.wiggleKey > 0
        ? TweenAnimationBuilder<double>(
            key: ValueKey<int>(widget.wiggleKey),
            tween: Tween<double>(begin: 0.0, end: 1.0),
            duration: const Duration(milliseconds: 600),
            builder: (context, value, child) {
              final double angle =
                  math.sin(value * math.pi * 2) * 0.09 * (1 - value);
              return Transform.rotate(angle: angle, child: child);
            },
            child: card,
          )
        : card;

    return GestureDetector(
      onTapDown: (_) => setState(() => _scale = 0.92),
      onTapUp: (_) => setState(() => _scale = 1.0),
      onTapCancel: () => setState(() => _scale = 1.0),
      onTap: widget.onTap,
      child: AnimatedScale(
        scale: _scale,
        duration: const Duration(milliseconds: 120),
        child: wiggled,
      ),
    );
  }
}
