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
import '../widgets/pressable_scale.dart';
import '../widgets/progress_bar.dart';

/// My Sticker Book — the child's reward board (Step 2d polish).
///
/// Shows total stars, progress to the next sticker, and every
/// sticker: unlocked ones in colour, locked ones greyed out with the
/// star count needed to earn them. A genuinely new unlock is claimed
/// exactly once when the book is entered: that visit shows only the
/// new sticker artwork/name and a gold "NEW!" badge. Re-entering or
/// restarting does not announce it again. Tapping an unlocked sticker
/// pops it and says its name out loud.
class StickerBookScreen extends StatefulWidget {
  const StickerBookScreen({super.key});

  @override
  State<StickerBookScreen> createState() => _StickerBookScreenState();
}

class _StickerBookScreenState extends State<StickerBookScreen> {
  AudioService? _audioService;
  List<String> _bannerStickerIds = const <String>[];
  bool _claimedBanner = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _audioService = context.read<AudioService>();
    if (!_claimedBanner) {
      _claimedBanner = true;
      // Claim in a post-frame callback rather than during build. The
      // IDs are then held only by this screen visit; ProgressService
      // has already recorded the unlock as announced, and consuming
      // the queue prevents the banner/badge on every later entry.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        final List<String> claimed = context
            .read<ProgressService>()
            .consumeStickerBookBannerIds();
        if (claimed.isNotEmpty) {
          setState(() => _bannerStickerIds = claimed);
        }
      });
    }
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
              if (_bannerStickerIds.isNotEmpty)
                _NewStickerBanner(
                  stickerIds: _bannerStickerIds,
                  calm: calm,
                  allCollected: allUnlocked,
                ),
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
                          isNew: _bannerStickerIds.contains(sticker.id),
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

/// A slim celebration strip for stickers claimed as genuinely new on
/// this Sticker Book visit.
///
/// It deliberately shows only the newly unlocked sticker artwork and
/// matching name(s) — no Finn beside the reward — so the icon the
/// child sees is unambiguously the sticker that was just earned.
class _NewStickerBanner extends StatelessWidget {
  const _NewStickerBanner({
    required this.stickerIds,
    required this.calm,
    required this.allCollected,
  });

  final List<String> stickerIds;
  final bool calm;
  final bool allCollected;

  @override
  Widget build(BuildContext context) {
    final List<Sticker> stickers = stickerIds
        .map((id) => allStickers.where((s) => s.id == id).firstOrNull)
        .whereType<Sticker>()
        .toList();
    if (stickers.isEmpty) return const SizedBox.shrink();

    final String names = stickers.map((s) => s.name).join(' • ');
    final String label = stickers.length == 1
        ? 'New sticker: $names!'
        : 'New stickers: $names!';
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
              color: Colors.black.withValues(alpha: calm ? 0.05 : 0.08),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: stickers.length <= 3
            ? Row(
                children: [
                  for (final Sticker sticker in stickers) ...[
                    SoftIllustration(
                      assetPath: sticker.imageAsset,
                      fallbackEmoji: sticker.emoji,
                      size: 58,
                      borderRadius: 17,
                      semanticsLabel: sticker.name,
                    ),
                    const SizedBox(width: 12),
                  ],
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(label, style: AppTextStyles.speechBubble),
                        if (allCollected)
                          Text(
                            'You collected them all! Amazing!',
                            style: AppTextStyles.bodySoft,
                          ),
                      ],
                    ),
                  ),
                ],
              )
            : Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Wrap(
                    alignment: WrapAlignment.center,
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final Sticker sticker in stickers)
                        SoftIllustration(
                          assetPath: sticker.imageAsset,
                          fallbackEmoji: sticker.emoji,
                          size: 46,
                          borderRadius: 14,
                          semanticsLabel: sticker.name,
                        ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    label,
                    style: AppTextStyles.speechBubble,
                    textAlign: TextAlign.center,
                  ),
                  if (allCollected)
                    Text(
                      'You collected them all! Amazing!',
                      style: AppTextStyles.bodySoft,
                      textAlign: TextAlign.center,
                    ),
                ],
              ),
      ),
    );
  }
}

/// One sticker tile. Unlocked tiles are full colour; locked ones are
/// greyed out with a lock and the stars still needed. A sticker claimed
/// as new on this visit wears a gold "NEW!" badge. Tapping pops the tile and,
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
