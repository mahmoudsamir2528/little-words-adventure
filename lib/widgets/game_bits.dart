import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../data/stickers_data.dart';
import '../models/sticker.dart';
import '../utils/app_colors.dart';
import '../utils/app_text_styles.dart';
import 'illustration.dart';
import 'pressable_scale.dart';
import 'star_burst.dart';

/// Calm-aware pacing for celebration delays: in calm mode everything
/// runs ~1.65x slower so the moment feels unhurried.
Duration gentleDuration(int milliseconds, bool calm) =>
    Duration(milliseconds: calm ? (milliseconds * 33) ~/ 20 : milliseconds);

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
    this.stickerIds = const <String>[],
  });

  final String praise;
  final bool calm;
  final List<String> stickerIds;

  @override
  Widget build(BuildContext context) {
    return Positioned.fill(
      child: TweenAnimationBuilder<double>(
        tween: Tween<double>(begin: 0.0, end: 1.0),
        duration: Duration(milliseconds: calm ? 600 : 320),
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
          color: AppColors.card(calm).withValues(alpha: calm ? 0.64 : 0.45),
          child: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (calm)
                  Icon(
                    Icons.star_rounded,
                    size: 104,
                    color: AppColors.star(true),
                  )
                else
                  const StarBurst(size: 120),
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 26,
                    vertical: 12,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.card(calm),
                    borderRadius: BorderRadius.circular(28),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.10),
                        blurRadius: 14,
                        offset: const Offset(0, 5),
                      ),
                    ],
                  ),
                  child: Text(
                    praise,
                    style: AppTextStyles.heading,
                    textAlign: TextAlign.center,
                  ),
                ),
                if (stickerIds.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  StickerUnlockNotice(
                    stickerIds: stickerIds,
                    calm: calm,
                    compact: true,
                  ),
                ],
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
    this.semanticsLabel = 'Hear it again',
  });

  final IconData icon;
  final Color color;
  final VoidCallback onPressed;
  final String semanticsLabel;

  @override
  Widget build(BuildContext context) {
    return PressableScale(
      child: Container(
        width: 72,
        height: 72,
        decoration: BoxDecoration(
          color: color,
          shape: BoxShape.circle,
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.12),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: IconButton(
          tooltip: semanticsLabel,
          icon: Icon(icon, size: 34, color: Colors.white),
          onPressed: onPressed,
        ),
      ),
    );
  }
}

/// Clear, shared "new sticker" notice for dialogs/celebrations.
///
/// Shows the actual sticker artwork (not an emoji placeholder) and
/// name so the reward is unmistakable to both child and parent.
class StickerUnlockNotice extends StatelessWidget {
  const StickerUnlockNotice({
    super.key,
    required this.stickerIds,
    this.calm = false,
    this.compact = false,
  });

  final List<String> stickerIds;
  final bool calm;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final List<Sticker> stickers = stickerIds
        .map((id) => allStickers.where((s) => s.id == id).firstOrNull)
        .whereType<Sticker>()
        .toList();
    if (stickers.isEmpty) return const SizedBox.shrink();

    final double artSize = compact ? 54 : 68;
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 14 : 18,
        vertical: compact ? 10 : 12,
      ),
      decoration: BoxDecoration(
        color: AppColors.calmify(const Color(0xFFFFF3D6), calm, amount: 0.45),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: AppColors.star(calm).withValues(alpha: 0.75),
          width: 2,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          for (final Sticker sticker in stickers) ...[
            SoftIllustration(
              assetPath: sticker.imageAsset,
              fallbackEmoji: sticker.emoji,
              size: artSize,
              borderRadius: artSize * 0.28,
              semanticsLabel: sticker.name,
            ),
            const SizedBox(width: 12),
          ],
          Flexible(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.auto_awesome_rounded,
                      size: 20,
                      color: AppColors.deep(AppColors.star(calm), calm),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      stickers.length == 1 ? 'New sticker!' : 'New stickers!',
                      style: AppTextStyles.body.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
                Text(
                  stickers.map((s) => s.name).join(' • '),
                  style: AppTextStyles.body,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
