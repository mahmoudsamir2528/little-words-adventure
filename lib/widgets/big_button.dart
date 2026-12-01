import 'package:flutter/material.dart';

import '../utils/app_text_styles.dart';
import '../utils/constants.dart';

/// A big, friendly, rounded button for little fingers.
///
/// Minimum height is [AppConstants.minTouchTarget] (72dp) so it is easy
/// to hit. Uses a solid cheerful colour, bold white text, and a soft
/// shadow. The press feedback comes from the built-in Material ripple.
class BigButton extends StatelessWidget {
  const BigButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.color = const Color(0xFFFF8A65),
    this.icon,
    this.height = AppConstants.minTouchTarget,
    this.width,
  });

  final String label;
  final VoidCallback onPressed;
  final Color color;
  final IconData? icon;
  final double height;
  final double? width;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: height,
      width: width,
      child: ElevatedButton(
        onPressed: onPressed,
        style: ElevatedButton.styleFrom(
          backgroundColor: color,
          foregroundColor: Colors.white,
          elevation: 4,
          shadowColor: Colors.black.withValues(alpha: 0.20),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(24),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 24),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (icon != null) ...[
              Icon(icon, size: 28, color: Colors.white),
              const SizedBox(width: 10),
            ],
            Flexible(
              child: Text(
                label,
                style: AppTextStyles.button,
                textAlign: TextAlign.center,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
