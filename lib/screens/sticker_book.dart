import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../data/stickers_data.dart';
import '../services/audio/audio_service.dart';
import '../services/progress/progress_service.dart';
import '../utils/app_colors.dart';
import '../utils/app_text_styles.dart';

/// My Sticker Book — the child's reward board.
///
/// Shows total stars and every sticker: unlocked ones in colour,
/// locked ones greyed out with the star count needed to earn them.
/// Tapping an unlocked sticker says its name out loud.
class StickerBookScreen extends StatelessWidget {
  const StickerBookScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final ProgressService progress = context.watch<ProgressService>();
    final AudioService audio = context.read<AudioService>();

    return Scaffold(
      backgroundColor: AppColors.cream,
      appBar: AppBar(
        title: const Text('My Sticker Book', style: AppTextStyles.heading),
        backgroundColor: AppColors.sunny,
        foregroundColor: AppColors.ink,
        elevation: 0,
        centerTitle: true,
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(20),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.star_rounded,
                    color: Color(0xFFFFB300), size: 36),
                const SizedBox(width: 8),
                Text(
                  '${progress.totalStars} stars',
                  style: AppTextStyles.heading,
                ),
              ],
            ),
          ),
          Expanded(
            child: GridView.builder(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                mainAxisSpacing: 14,
                crossAxisSpacing: 14,
                childAspectRatio: 1.05,
              ),
              itemCount: allStickers.length,
              itemBuilder: (context, index) {
                final sticker = allStickers[index];
                final bool unlocked =
                    progress.isStickerUnlocked(sticker.id);
                return GestureDetector(
                  onTap: unlocked
                      ? () {
                          audio.playStar();
                          audio.speak(sticker.name);
                        }
                      : () {
                          audio.playPop();
                        },
                  child: Container(
                    decoration: BoxDecoration(
                      color: unlocked
                          ? Colors.white
                          : Colors.grey.shade200,
                      borderRadius: BorderRadius.circular(28),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.08),
                          blurRadius: 10,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          unlocked ? sticker.emoji : '🔒',
                          style: const TextStyle(fontSize: 52),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          unlocked ? sticker.name : '???',
                          style: AppTextStyles.body,
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          unlocked
                              ? sticker.description
                              : '${sticker.starsRequired} stars to unlock',
                          style: AppTextStyles.caption,
                          textAlign: TextAlign.center,
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
