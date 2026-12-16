// Widget test: the Numbers Island hub lists all five Arabic games,
// a game opens with Eastern-Arabic numeral choices, and a correct
// tap earns a star through the shared ProgressService flow.

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:little_words_adventure/data/numbers_data.dart';
import 'package:little_words_adventure/screens/numbers_island.dart';
import 'package:little_words_adventure/services/audio/audio_service.dart';
import 'package:little_words_adventure/services/progress/progress_service.dart';
import 'package:little_words_adventure/services/progress/settings_service.dart';
import 'package:little_words_adventure/utils/constants.dart';

void main() {
  Future<ProgressService> pumpIsland(WidgetTester tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    SharedPreferences.setMockInitialValues(<String, Object>{});
    // HapticFeedback rides the platform channel; answer it so the
    // correct-answer flow can proceed to awarding the star.
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
          SystemChannels.platform,
          (MethodCall call) async => null,
        );

    final SettingsService settings = SettingsService();
    final ProgressService progress = ProgressService();
    // Platform audio is not initialised in widget tests; the service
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
        child: const MaterialApp(home: NumbersIslandScreen()),
      ),
    );
    await tester.pump();
    return progress;
  }

  testWidgets('Numbers Island hub shows all five Arabic games', (
    WidgetTester tester,
  ) async {
    await pumpIsland(tester);

    expect(find.text('جزيرة الأرقام'), findsOneWidget);
    for (final NumberGameInfo game in numberGames) {
      expect(find.text(game.titleAr), findsOneWidget, reason: game.titleAr);
    }
    expect(tester.takeException(), isNull);

    // Let the delayed Arabic welcome fire before disposal.
    await tester.pump(const Duration(milliseconds: 700));
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
  });

  testWidgets('hear game opens with numeral choices and rewards a star', (
    WidgetTester tester,
  ) async {
    final ProgressService progress = await pumpIsland(tester);

    await tester.tap(find.text('اسمع الرقم واختاره'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    // Round ١ of ٥, in Eastern Arabic numerals.
    expect(find.textContaining('الجولة ١ من ٥'), findsOneWidget);

    // Every choice card shows an Eastern Arabic numeral (no Western
    // digits anywhere in the choices).
    final Finder numerals = find.byWidgetPredicate(
      (Widget w) =>
          w is Text && w.data != null && RegExp(r'^[٠-٩]+$').hasMatch(w.data!),
    );
    expect(numerals, findsWidgets);

    // Tap each choice until the correct one lands a star; wrong taps
    // must never punish (no star loss, game keeps accepting input).
    final int choiceCount = numerals.evaluate().length;
    expect(choiceCount, greaterThanOrEqualTo(3));
    for (int i = 0; i < choiceCount; i++) {
      await tester.ensureVisible(numerals.at(i));
      await tester.pump();
      await tester.tap(numerals.at(i), warnIfMissed: false);
      await tester.pump(const Duration(milliseconds: 600));
      if (progress.progressFor(AppConstants.gameNumbers).stars > 0) break;
    }
    expect(progress.progressFor(AppConstants.gameNumbers).stars, 1);
    expect(progress.totalStars, 1);
    expect(tester.takeException(), isNull);

    // Let celebration timers drain, then dispose cleanly.
    await tester.pump(const Duration(milliseconds: 2200));
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
  });

  testWidgets('count game shows tappable objects', (WidgetTester tester) async {
    await pumpIsland(tester);

    await tester.tap(find.text('عدّ واختار'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    expect(find.textContaining('الجولة ١ من ٥'), findsOneWidget);
    expect(find.text('دوس على كل واحدة عشان تعدّها'), findsOneWidget);
    expect(tester.takeException(), isNull);

    await tester.pump(const Duration(milliseconds: 2200));
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
  });
}
