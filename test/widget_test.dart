// Smoke test for the Step 2a app shell: the home map renders with
// Finn, the title, and all four island cards.

import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:little_words_adventure/app.dart';
import 'package:little_words_adventure/services/audio/audio_service.dart';
import 'package:little_words_adventure/services/progress/progress_service.dart';
import 'package:little_words_adventure/services/progress/settings_service.dart';

void main() {
  testWidgets('Home map smoke test', (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({});

    final SettingsService settings = SettingsService();
    final ProgressService progress = ProgressService();
    final AudioService audio = AudioService();
    await settings.init();
    await progress.init();
    await audio.init(settings.settings);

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
    expect(find.text('Letter Lagoon'), findsOneWidget);
    expect(find.text('Word Woods'), findsOneWidget);
    expect(find.text('Listening Lake'), findsOneWidget);
    expect(find.text('Color Cove'), findsOneWidget);
  });
}
