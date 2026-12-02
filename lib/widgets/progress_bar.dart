import 'package:flutter/material.dart';

import '../utils/app_colors.dart';
import '../utils/app_text_styles.dart';

/// A soft rounded progress bar with a star count label.
///
/// Used on the home screen and the sticker book to show how many stars
/// the child has earned.
class StarProgressBar extends StatelessWidget {
  const StarProgressBar({
    super.key,
    required this.stars,
    required this.nextMilestone,
  });

  final int stars;
  final int nextMilestone;

  @override
  Widget build(BuildContext context) {
    final double progress = nextMilestone <= 0
        ? 1.0
        : (stars / nextMilestone).clamp(0.0, 1.0);
    final bool complete = stars >= nextMilestone;
    return LayoutBuilder(
      builder: (context, constraints) {
        final bool compact = constraints.maxWidth < 400;
        final String label = complete
            ? (compact ? 'All collected!' : 'All stickers collected!')
            : 'next sticker: $nextMilestone ⭐';
        return Row(
          children: [
            const Icon(Icons.star_rounded, color: Color(0xFFFFB300), size: 30),
            const SizedBox(width: 6),
            Text('$stars', style: AppTextStyles.heading),
            SizedBox(width: compact ? 8 : 12),
            Expanded(
              child: ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: LinearProgressIndicator(
                  value: progress,
                  minHeight: 16,
                  backgroundColor: Colors.white.withValues(alpha: 0.65),
                  valueColor: const AlwaysStoppedAnimation<Color>(
                    AppColors.sunny,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 8),
            SizedBox(
              width: compact ? 118 : 176,
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerRight,
                child: Text(
                  label,
                  style: AppTextStyles.caption,
                  maxLines: 1,
                  textAlign: TextAlign.right,
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}
