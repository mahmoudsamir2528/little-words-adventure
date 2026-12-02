import 'package:flutter/material.dart';

import 'package:provider/provider.dart';

import '../services/progress/settings_service.dart';
import '../utils/app_colors.dart';
import '../utils/app_text_styles.dart';
import '../utils/constants.dart';
import 'pressable_scale.dart';

/// A big, friendly, rounded button for little fingers.
///
/// Minimum height is [AppConstants.minTouchTarget] (72dp) so it is easy
/// to hit. Uses a solid cheerful colour, bold white text, a soft
/// shadow, Material ripple, and shared tactile press scaling.
///
/// Contrast note: always pair [color] with [textColor] so the label
/// stays readable — white text needs a deep tone (e.g. the Sticker
/// Book's deep orange), never a pale yellow.
class BigButton extends StatelessWidget {
  const BigButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.color,
    this.textColor = Colors.white,
    this.icon,
    this.height = AppConstants.minTouchTarget,
    this.width,
  });

  final String label;
  final VoidCallback onPressed;
  final Color? color;

  /// Label/icon colour. Defaults to white; use a dark tone when the
  /// button [color] is light (e.g. pale yellow).
  final Color textColor;
  final IconData? icon;
  final double height;
  final double? width;

  @override
  Widget build(BuildContext context) {
    bool calm = false;
    try {
      calm = context.watch<SettingsService>().calmMode;
    } on ProviderNotFoundException {
      calm = false;
    }
    final Color effectiveColor =
        color ?? (calm ? AppColors.calmCoral : AppColors.coral);
    return PressableScale(
      child: SizedBox(
        height: height,
        width: width,
        child: ElevatedButton(
          onPressed: onPressed,
          style: ElevatedButton.styleFrom(
            backgroundColor: effectiveColor,
            foregroundColor: textColor,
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
                Icon(icon, size: 28, color: textColor),
                const SizedBox(width: 10),
              ],
              Flexible(
                child: Text(
                  label,
                  style: AppTextStyles.button.copyWith(color: textColor),
                  textAlign: TextAlign.center,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
