import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../data/stickers_data.dart';
import '../models/sticker.dart';
import '../services/audio/audio_service.dart';
import '../services/progress/progress_service.dart';
import '../services/progress/settings_service.dart';
import '../utils/app_colors.dart';
import '../utils/app_text_styles.dart';
import '../widgets/illustration.dart';
import '../widgets/mascot_widget.dart';
import '../widgets/pressable_scale.dart';
import '../widgets/progress_bar.dart';

/// My Sticker Book — the child's reward board (Step 2d polish).
///
/// Shows total stars, progress to the next sticker, and every
/// sticker: unlocked ones in colour, locked ones greyed out with the
/// star count needed to earn them. The sticker unlocked most
/// recently in this session wears a gold "NEW!" badge and gets a
/// little Finn celebration at the top. Tapping an unlocked sticker
/// pops it and says its name out loud.
class StickerBookScreen extends StatefulWidget {
  const StickerBookScreen({super.key});

  @override
  State<StickerBookScreen> createState() => _StickerBookScreenState();
}

class _StickerBookScreenState extends State<StickerBookScreen> {
  AudioService? _audioService;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _audioService = context.read<AudioService>();
  }

  @override
  void dispose() {
    _audioService?.clearPendingSpeech();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ProgressService progress = context.watch<ProgressService>();
    final bool calm = context.watch<SettingsService>().calmMode;
    final int totalStars = progress.totalStars;
    final Sticker? nextSticker = _nextLockedSticker(totalStars);
    final String? newStickerId = progress.lastUnlockedStickerId;
    final bool allUnlocked = nextSticker == null;

    return Scaffold(
      backgroundColor: calm ? AppColors.calmCream : AppColors.cream,
      appBar: AppBar(
        title: const Text('My Sticker Book', style: AppTextStyles.heading),
        backgroundColor: calm ? AppColors.calmSunny : AppColors.sunny,
        foregroundColor: AppColors.ink,
        elevation: 0,
        centerTitle: true,
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 760),
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 4),
                child: StarProgressBar(
                  stars: totalStars,
                  nextMilestone: nextSticker?.starsRequired ?? totalStars,
                ),
              ),
              if (newStickerId != null && !allUnlocked)
                _NewStickerBanner(stickerId: newStickerId, calm: calm)
              else if (allUnlocked)
                _AllCollectedBanner(calm: calm),
              Expanded(
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    final int columns = constraints.maxWidth >= 640 ? 3 : 2;
                    return GridView.builder(
                      padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
                      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: columns,
                        mainAxisSpacing: 14,
                        crossAxisSpacing: 14,
                        // Fixed height for the exact art/name/
                        // description slots below; width-derived
                        // aspect ratios made narrow tiles cramped
                        // and wide tiles cavernous.
                        mainAxisExtent: 186,
                      ),
                      itemCount: allStickers.length,
                      itemBuilder: (context, index) {
                        final Sticker sticker = allStickers[index];
                        final bool unlocked = progress.isStickerUnlocked(
                          sticker.id,
                        );
                        return _StickerTile(
                          sticker: sticker,
                          unlocked: unlocked,
                          isNew: sticker.id == newStickerId,
                          calm: calm,
                        );
                      },
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// The next sticker the child has not earned yet, or null when the
  /// book is complete.
  Sticker? _nextLockedSticker(int totalStars) {
    for (final Sticker sticker in allStickers) {
      if (totalStars < sticker.starsRequired) return sticker;
    }
    return null;
  }
}

/// A slim celebration strip shown when a sticker was unlocked this
/// session: Finn cheering next to the new sticker's name.
class _NewStickerBanner extends StatelessWidget {
  const _NewStickerBanner({required this.stickerId, required this.calm});

  final String stickerId;
  final bool calm;

  @override
  Widget build(BuildContext context) {
    final Sticker sticker = allStickers.firstWhere((s) => s.id == stickerId);
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 10, 20, 0),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        decoration: BoxDecoration(
          color: AppColors.card(calm),
          borderRadius: BorderRadius.circular(24),
          border: Border.all(
            color: AppColors.star(calm).withValues(alpha: 0.75),
            width: 2,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.08),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Row(
          children: [
            MascotWidget(
              expression: MascotExpression.cheer,
              size: 56,
              motion: MascotMotion.celebrate,
            ),
            const SizedBox(width: 12),
            SoftIllustration(
              assetPath: sticker.imageAsset,
              fallbackEmoji: sticker.emoji,
              size: 54,
              borderRadius: 16,
              semanticsLabel: sticker.name,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                'New sticker: ${sticker.name}!',
                style: AppTextStyles.speechBubble,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Shown when every sticker is earned.
class _AllCollectedBanner extends StatelessWidget {
  const _AllCollectedBanner({required this.calm});

  final bool calm;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 10, 20, 0),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        decoration: BoxDecoration(
          color: AppColors.card(calm),
          borderRadius: BorderRadius.circular(24),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.08),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Row(
          children: [
            MascotWidget(
              expression: MascotExpression.cheer,
              size: 56,
              motion: MascotMotion.celebrate,
            ),
            const SizedBox(width: 12),
            const Expanded(
              child: Text(
                'You collected them all! Amazing!',
                style: AppTextStyles.speechBubble,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// One sticker tile. Unlocked tiles are full colour; locked ones are
/// greyed out with a lock and the stars still needed. The newest
/// sticker wears a gold "NEW!" badge. Tapping pops the tile and,
/// when unlocked, says the sticker's name out loud.
class _StickerTile extends StatelessWidget {
  const _StickerTile({
    required this.sticker,
    required this.unlocked,
    required this.isNew,
    required this.calm,
  });

  final Sticker sticker;
  final bool unlocked;
  final bool isNew;
  final bool calm;

  @override
  Widget build(BuildContext context) {
    final AudioService audio = context.read<AudioService>();
    final Widget tile = Container(
      width: double.infinity,
      height: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: unlocked ? AppColors.card(calm) : AppColors.softSurface(calm),
        borderRadius: BorderRadius.circular(28),
        border: isNew
            ? Border.all(color: AppColors.star(calm), width: 3)
            : null,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.08),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Stack(
        alignment: Alignment.center,
        children: [
          Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SizedBox(
                height: 86,
                child: Center(
                  child: unlocked
                      ? SoftIllustration(
                          assetPath: sticker.imageAsset,
                          fallbackEmoji: sticker.emoji,
                          size: 86,
                          borderRadius: 26,
                          semanticsLabel: sticker.name,
                        )
                      : Container(
                          width: 86,
                          height: 86,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: AppColors.card(calm).withValues(alpha: 0.82),
                            borderRadius: BorderRadius.circular(26),
                            border: Border.all(
                              color: AppColors.card(calm),
                              width: 3,
                            ),
                          ),
                          child: const Icon(
                            Icons.lock_rounded,
                            size: 42,
                            color: AppColors.inkSoft,
                          ),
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
                      unlocked ? sticker.name : '???',
                      style: AppTextStyles.body.copyWith(height: 1.0),
                      textAlign: TextAlign.center,
                      maxLines: 1,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 4),
              SizedBox(
                height: 36,
                child: Center(
                  child: Text(
                    unlocked
                        ? sticker.description
                        : '${sticker.starsRequired} stars to unlock',
                    style: AppTextStyles.caption.copyWith(height: 1.15),
                    textAlign: TextAlign.center,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ),
            ],
          ),
          if (isNew)
            Positioned(
              top: 10,
              right: 10,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: AppColors.star(calm),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Text(
                  'NEW!',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w900,
                    color: AppColors.ink,
                  ),
                ),
              ),
            ),
        ],
      ),
    );

    return PressableScale(
      semanticsLabel: unlocked
          ? '${sticker.name} sticker'
          : 'Locked sticker. ${sticker.starsRequired} stars to unlock.',
      onTap: () {
        if (unlocked) {
          audio.playStar();
          audio.speak('${sticker.name}!');
        } else {
          audio.playPop();
          audio.speak('Keep playing to unlock a sticker!');
        }
      },
      child: tile,
    );
  }
}
