import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../data/stickers_data.dart';
import '../services/audio/audio_service.dart';
import '../services/progress/progress_service.dart';
import '../services/progress/settings_service.dart';
import '../utils/app_colors.dart';
import '../utils/app_text_styles.dart';
import '../utils/constants.dart';
import '../widgets/page_transitions.dart';

/// Grown-Ups Corner — parent settings.
///
/// Reached only through the press-and-hold gate on the home screen.
/// Sound, calm mode, Arabic greeting, progress overview, progress
/// reset, and the privacy note. No links, no accounts, no data
/// leaves the device.
class ParentsScreen extends StatelessWidget {
  const ParentsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final SettingsService settings = context.watch<SettingsService>();
    final ProgressService progress = context.watch<ProgressService>();
    final AudioService audio = context.read<AudioService>();

    Future<void> syncAudio() async {
      await audio.syncFromSettings(context.read<SettingsService>().settings);
    }

    return Scaffold(
      backgroundColor: settings.calmMode
          ? AppColors.calmCream
          : AppColors.cream,
      appBar: AppBar(
        title: const Text('Grown-Ups', style: AppTextStyles.heading),
        backgroundColor: AppColors.lavender,
        foregroundColor: AppColors.ink,
        elevation: 0,
        centerTitle: true,
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          _sectionTitle('Your child\u2019s stars'),
          Card(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
            ),
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(
                        Icons.star_rounded,
                        color: Color(0xFFFFB300),
                        size: 30,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        '${progress.totalStars} stars in total',
                        style: AppTextStyles.heading,
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  for (final (String id, String name) in _gameRows)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 6),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(name, style: AppTextStyles.body),
                          ),
                          Text(
                            '${progress.progressFor(id).stars} ⭐',
                            style: AppTextStyles.body,
                          ),
                        ],
                      ),
                    ),
                  const SizedBox(height: 4),
                  Text(
                    '${progress.unlockedStickers.length} of ${allStickers.length} stickers unlocked',
                    style: AppTextStyles.caption,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          _sectionTitle('Settings'),
          SwitchListTile(
            title: const Text('Sound', style: AppTextStyles.body),
            subtitle: const Text(
              'Voice and sound effects',
              style: AppTextStyles.caption,
            ),
            value: settings.soundOn,
            onChanged: (value) async {
              await settings.setSoundOn(value);
              await syncAudio();
            },
          ),
          SwitchListTile(
            title: const Text('Calm Mode', style: AppTextStyles.body),
            subtitle: const Text(
              'Softer colours, slower animations, gentler sounds',
              style: AppTextStyles.caption,
            ),
            value: settings.calmMode,
            onChanged: (value) async {
              await settings.setCalmMode(value);
              await syncAudio();
            },
          ),
          SwitchListTile(
            title: const Text(
              'Arabic home greeting',
              style: AppTextStyles.body,
            ),
            subtitle: const Text(
              'Finn\u2019s greeting bubble shows Arabic. His voice stays '
              'in English, so the learning never switches language.',
              style: AppTextStyles.caption,
            ),
            value: settings.greetingArabic,
            onChanged: (value) async {
              await settings.setGreetingArabic(value);
            },
          ),
          const SizedBox(height: 12),
          Card(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
            ),
            child: const Padding(
              padding: EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Privacy', style: AppTextStyles.heading),
                  SizedBox(height: 8),
                  Text(
                    'Little Words Adventure collects no personal data. '
                    'Stars, stickers and settings are stored only on this '
                    'device. There are no ads, no purchases, no accounts, '
                    'no links to the outside, no third-party tracking, '
                    'and the app works fully offline.',
                    style: AppTextStyles.bodySoft,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 20),
          OutlinedButton(
            onPressed: () async {
              final bool? confirmed = await showGentleDialog<bool>(
                context: context,
                calm: settings.calmMode,
                builder: (context) => AlertDialog(
                  title: const Text('Reset progress?'),
                  content: const Text(
                    'This erases all stars and stickers on this device.',
                  ),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.of(context).pop(false),
                      child: const Text('Cancel'),
                    ),
                    TextButton(
                      onPressed: () => Navigator.of(context).pop(true),
                      child: const Text('Reset'),
                    ),
                  ],
                ),
              );
              if (confirmed == true && context.mounted) {
                await context.read<ProgressService>().resetProgress();
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Progress reset.')),
                  );
                }
              }
            },
            style: OutlinedButton.styleFrom(
              minimumSize: const Size(
                double.infinity,
                AppConstants.minTouchTarget,
              ),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(24),
              ),
            ),
            child: const Text('Reset progress', style: AppTextStyles.body),
          ),
          const SizedBox(height: 24),
          Center(
            child: Text(
              '${AppConstants.appName} v${AppConstants.appVersion}',
              style: AppTextStyles.caption,
            ),
          ),
        ],
      ),
    );
  }
}

/// Game ids with their parent-facing names, for the progress view.
const List<(String, String)> _gameRows = [
  (AppConstants.gameAbc, 'Letter Lagoon'),
  (AppConstants.gameWords, 'Word Woods'),
  (AppConstants.gameListen, 'Listening Lake'),
  (AppConstants.gameDiscovery, 'Color Cove'),
];

Widget _sectionTitle(String title) {
  return Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: Text(title, style: AppTextStyles.heading),
  );
}
