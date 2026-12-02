import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../utils/app_text_styles.dart';
import 'star_burst.dart';

/// Calm-aware pacing for celebration delays: in calm mode everything
/// runs ~1.5x slower so the moment feels unhurried.
Duration gentleDuration(int milliseconds, bool calm) =>
    Duration(milliseconds: calm ? (milliseconds * 3) ~/ 2 : milliseconds);

/// A soft tap on correct answers. Skipped in calm mode, where the
/// experience stays still and quiet. Safe on platforms without a
/// vibrator (web/desktop) — the call is a no-op there.
Future<void> celebrateHaptic(bool calm) async {
  if (calm) return;
  try {
    await HapticFeedback.lightImpact();
  } catch (_) {
    // No vibrator on this device — ignore.
  }
}

/// Shared bits for the mini-games (Steps 2b/2c).
///
/// - [CelebrationOverlay]: a soft full-screen celebration shown
///   briefly after a correct answer (spinning star + praise). In
///   calm mode the star stays still.
/// - [RoundIconButton]: a big round speaker button for replaying a
///   spoken prompt.
class CelebrationOverlay extends StatelessWidget {
  const CelebrationOverlay({
    super.key,
    required this.praise,
    required this.calm,
  });

  final String praise;
  final bool calm;

  @override
  Widget build(BuildContext context) {
    return Positioned.fill(
      child: TweenAnimationBuilder<double>(
        tween: Tween<double>(begin: 0.0, end: 1.0),
        duration: Duration(milliseconds: calm ? 500 : 320),
        curve: calm ? Curves.easeInOut : Curves.easeOutCubic,
        builder: (context, value, child) {
          return Opacity(
            opacity: value,
            child: Transform.scale(
              scale: calm ? 1.0 : 0.97 + (0.03 * value),
              child: child,
            ),
          );
        },
        child: Container(
          color: Colors.white.withValues(alpha: 0.45),
          child: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (calm)
                  const Icon(
                    Icons.star_rounded,
                    size: 110,
                    color: Color(0xFFFFD93D),
                  )
                else
                  const StarBurst(size: 120),
                const SizedBox(height: 12),
                Text(
                  praise,
                  style: AppTextStyles.heading.copyWith(
                    shadows: const [
                      Shadow(
                        color: Color(0xFFFFFFFF),
                        blurRadius: 12,
                        offset: Offset(0, 0),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class RoundIconButton extends StatelessWidget {
  const RoundIconButton({
    super.key,
    required this.icon,
    required this.color,
    required this.onPressed,
  });

  final IconData icon;
  final Color color;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 56,
      height: 56,
      decoration: BoxDecoration(
        color: color,
        shape: BoxShape.circle,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.12),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: IconButton(
        icon: Icon(icon, size: 28, color: Colors.white),
        onPressed: onPressed,
      ),
    );
  }
}
