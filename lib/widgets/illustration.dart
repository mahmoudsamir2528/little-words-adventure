import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../services/progress/settings_service.dart';

import '../utils/app_colors.dart';

/// A rounded, softly framed illustration with an emoji fallback.
///
/// Generated artwork is decorative learning support, never a single
/// point of failure: if an asset is missing or cannot decode, the
/// familiar emoji appears in exactly the same fixed square instead of
/// a broken-image box. Both paths are explicitly centered so emoji
/// baseline metrics cannot make a tile look off-centre.
class SoftIllustration extends StatelessWidget {
  const SoftIllustration({
    super.key,
    required this.assetPath,
    required this.fallbackEmoji,
    required this.size,
    this.borderRadius = 24,
    this.backgroundColor = AppColors.cream,
    this.semanticsLabel,
  });

  final String? assetPath;
  final String fallbackEmoji;
  final double size;
  final double borderRadius;
  final Color backgroundColor;
  final String? semanticsLabel;

  Widget _fallback(Color effectiveBackground) {
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      color: effectiveBackground,
      child: SizedBox(
        width: size * 0.82,
        height: size * 0.82,
        child: FittedBox(
          fit: BoxFit.contain,
          alignment: Alignment.center,
          child: Text(
            fallbackEmoji,
            style: TextStyle(fontSize: size * 0.72, height: 1.0),
            textAlign: TextAlign.center,
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    bool calm = false;
    try {
      calm = context.watch<SettingsService>().calmMode;
    } on ProviderNotFoundException {
      calm = false;
    }
    final Color effectiveBackground = calm && backgroundColor == AppColors.cream
        ? AppColors.calmCream
        : backgroundColor;
    final String? path = assetPath;
    final Widget content = path == null
        ? _fallback(effectiveBackground)
        : Image.asset(
            path,
            width: size,
            height: size,
            fit: BoxFit.cover,
            alignment: Alignment.center,
            semanticLabel: semanticsLabel,
            errorBuilder: (context, error, stackTrace) =>
                _fallback(effectiveBackground),
          );

    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: effectiveBackground,
        borderRadius: BorderRadius.circular(borderRadius),
        border: Border.all(color: AppColors.card(calm), width: 3),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.10),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(borderRadius - 3),
        child: SizedBox(width: size, height: size, child: content),
      ),
    );
  }
}
