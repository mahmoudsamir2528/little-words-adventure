import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'services/audio/audio_service.dart';
import 'services/progress/progress_service.dart';
import 'services/progress/settings_service.dart';
import 'app.dart';

/// App entry point.
///
/// Services are created and initialised here, then provided to the
/// whole widget tree. Audio stays in sync with settings automatically:
/// whenever settings change, the audio service re-reads them.
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final SettingsService settings = SettingsService();
  final ProgressService progress = ProgressService();
  final AudioService audio = AudioService();

  await settings.init();
  await progress.init();
  try {
    await audio.init(settings.settings);
  } catch (_) {
    // Audio/TTS initialisation must never block the game from opening.
    // Bundled pictures/effects and all gameplay remain usable silently
    // if a platform audio engine is unavailable.
  }

  settings.addListener(() {
    audio.syncFromSettings(settings.settings);
  });

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider<SettingsService>.value(value: settings),
        ChangeNotifierProvider<ProgressService>.value(value: progress),
        ChangeNotifierProvider<AudioService>.value(value: audio),
      ],
      child: const LittleWordsApp(),
    ),
  );
}
