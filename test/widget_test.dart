// ignore_for_file: deprecated_member_use
// Smoke test: splash hands off to the home map with Finn, the title,
// and all four island cards.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:little_words_adventure/app.dart';
import 'package:little_words_adventure/services/audio/audio_service.dart';
import 'package:little_words_adventure/services/progress/progress_service.dart';
import 'package:little_words_adventure/services/progress/settings_service.dart';

void main() {
  testWidgets('Splash to home map smoke test', (WidgetTester tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    SharedPreferences.setMockInitialValues(<String, Object>{});

    final SettingsService settings = SettingsService();
    final ProgressService progress = ProgressService();
    // Do not initialise platform audio in a widget test; the service
    // safely no-ops speech until init completes in the real app.
    final AudioService audio = AudioService();
    await settings.init();
    await progress.init();

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider<SettingsService>.value(value: settings),
          ChangeNotifierProvider<ProgressService>.value(value: progress),
          ChangeNotifierProvider<AudioService>.value(value: audio),
        ],
        child: const LittleWordsApp(),
      ),
    );
    await tester.pump();
    expect(find.text('Little Words Adventure'), findsOneWidget);

    // Splash timer (1.45s) plus the gentle route transition.
    await tester.pump(const Duration(milliseconds: 1500));
    await tester.pump(const Duration(milliseconds: 400));

    expect(find.text('Little Words Adventure'), findsOneWidget);
    expect(find.text('Letter Lagoon'), findsOneWidget);
    expect(find.text('Word Woods'), findsOneWidget);
    expect(find.text('Listening Lake'), findsOneWidget);
    expect(find.text('Color Cove'), findsOneWidget);
    expect(find.text('جزيرة الأرقام'), findsOneWidget);
    expect(find.text('Sound on'), findsOneWidget);
    expect(find.text('Calm off'), findsOneWidget);
    expect(tester.takeException(), isNull);

    // Let Finn's delayed home greeting fire before disposal.
    await tester.pump(const Duration(milliseconds: 750));
    // Dispose repeating decor/mascot animations and pending timers.
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
  });
}
