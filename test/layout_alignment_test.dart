// ignore_for_file: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:little_words_adventure/models/word.dart';
import 'package:little_words_adventure/screens/abc_playground.dart';
import 'package:little_words_adventure/screens/sticker_book.dart';
import 'package:little_words_adventure/services/audio/audio_service.dart';
import 'package:little_words_adventure/services/progress/progress_service.dart';
import 'package:little_words_adventure/services/progress/settings_service.dart';
import 'package:little_words_adventure/widgets/illustration.dart';
import 'package:little_words_adventure/widgets/word_tile.dart';
import 'package:little_words_adventure/widgets/world_decor.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  Future<({SettingsService settings, ProgressService progress})>
  services() async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    final SettingsService settings = SettingsService();
    final ProgressService progress = ProgressService();
    await settings.init();
    await progress.init();
    return (settings: settings, progress: progress);
  }

  Widget withServices(
    Widget child, {
    required SettingsService settings,
    required ProgressService progress,
  }) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider<SettingsService>.value(value: settings),
        ChangeNotifierProvider<ProgressService>.value(value: progress),
        ChangeNotifierProvider<AudioService>.value(value: AudioService()),
      ],
      child: MaterialApp(home: child),
    );
  }

  testWidgets('WordTile illustration and label share the tile centre', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: Center(
            child: SizedBox(
              width: 133,
              height: 150,
              child: WordTile(
                word: Word(
                  id: 'animal_cat',
                  text: 'Cat',
                  category: 'animals',
                  emoji: '🐱',
                  imageAsset: 'assets/images/words/cat.png',
                ),
                categoryId: 'animals',
                color: Colors.green,
                onTap: _noop,
              ),
            ),
          ),
        ),
      ),
    );

    final Offset tileCentre = tester.getCenter(find.byType(WordTile));
    expect(
      tester.getCenter(find.byType(SoftIllustration)).dx,
      closeTo(tileCentre.dx, 0.1),
    );
    expect(tester.getCenter(find.text('Cat')).dx, closeTo(tileCentre.dx, 0.1));
    expect(tester.takeException(), isNull);
  });

  testWidgets('island semantic cues are centred in their circles', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: Column(
            children: [
              IslandScene(islandId: 'abc', baseColor: Colors.blue, height: 88),
              IslandScene(
                islandId: 'listen',
                baseColor: Colors.teal,
                height: 88,
              ),
            ],
          ),
        ),
      ),
    );

    final Finder scenes = find.byType(IslandScene);
    expect(
      tester.getCenter(find.text('B')).dx,
      closeTo(tester.getCenter(scenes.at(0)).dx, 0.1),
    );
    expect(
      tester.getCenter(find.byIcon(Icons.hearing_rounded)).dx,
      closeTo(tester.getCenter(scenes.at(1)).dx, 0.1),
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('Letter Lagoon uses clean helper phrasing, not IPA', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final ({SettingsService settings, ProgressService progress}) s =
        await services();

    await tester.pumpWidget(
      withServices(
        const AbcPlaygroundScreen(),
        settings: s.settings,
        progress: s.progress,
      ),
    );
    await tester.pump();

    expect(find.text('A is for Apple'), findsOneWidget);
    expect(find.textContaining('/a/'), findsNothing);
    expect(tester.takeException(), isNull);

    // Let the delayed welcome prompt fire before disposing the tree.
    await tester.pump(const Duration(milliseconds: 650));
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
  });

  testWidgets('sticker lock and label share the tile centre', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final ({SettingsService settings, ProgressService progress}) s =
        await services();

    await tester.pumpWidget(
      withServices(
        const StickerBookScreen(),
        settings: s.settings,
        progress: s.progress,
      ),
    );
    await tester.pump();

    final Offset lockCentre = tester.getCenter(
      find.byIcon(Icons.lock_rounded).first,
    );
    final Offset labelCentre = tester.getCenter(find.text('???').first);
    expect(labelCentre.dx, closeTo(lockCentre.dx, 0.1));
    expect(tester.takeException(), isNull);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
  });
}

void _noop() {}
