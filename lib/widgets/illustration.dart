import 'package:flutter/material.dart';

import '../utils/app_colors.dart';

/// A rounded, softly framed illustration with an emoji fallback.
///
/// Generated artwork is decorative learning support, never a single
/// point of failure: if an asset is missing or cannot decode, the
/// familiar emoji appears in exactly the same space instead of a
/// broken-image box.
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

  Widget _fallback() {
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      color: backgroundColor,
      child: Text(
        fallbackEmoji,
        style: TextStyle(fontSize: size * 0.72, height: 1.0),
        textAlign: TextAlign.center,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final String? path = assetPath;
    final Widget content = path == null
        ? _fallback()
        : Image.asset(
            path,
            width: size,
            height: size,
            fit: BoxFit.cover,
            semanticLabel: semanticsLabel,
            errorBuilder: (context, error, stackTrace) => _fallback(),
          );

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(borderRadius),
        border: Border.all(color: Colors.white, width: 3),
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
        child: content,
      ),
    );
  }
}
