// ignore_for_file: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:little_words_adventure/screens/sticker_book.dart';
import 'package:little_words_adventure/services/audio/audio_service.dart';
import 'package:little_words_adventure/services/progress/progress_service.dart';
import 'package:little_words_adventure/services/progress/settings_service.dart';
import 'package:little_words_adventure/utils/constants.dart';
import 'package:little_words_adventure/widgets/mascot_widget.dart';

class _SilentAudioService extends AudioService {
  @override
  Future<void> speak(String text, {String language = 'en-US'}) async {}

  @override
  Future<void> playPop() async {}

  @override
  Future<void> playStar() async {}

  @override
  void clearPendingSpeech() {}
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('one-time sticker announcements', () {
    test('first unlock announces once; later stars do not repeat it', () async {
      SharedPreferences.setMockInitialValues(<String, Object>{});
      final ProgressService progress = ProgressService();
      await progress.init();

      expect(await progress.addStars(AppConstants.gameAbc), <String>['sun']);
      expect(progress.pendingStickerBookBannerIds, <String>['sun']);
      expect(progress.consumeStickerBookBannerIds(), <String>['sun']);
      expect(progress.consumeStickerBookBannerIds(), isEmpty);

      // More stars below the next threshold are not a new unlock.
      expect(await progress.addStars(AppConstants.gameAbc), isEmpty);
      expect(progress.pendingStickerBookBannerIds, isEmpty);

      // Crossing the next threshold announces only that sticker.
      expect(await progress.addStars(AppConstants.gameAbc, count: 3), <String>[
        'rainbow',
      ]);
      expect(progress.pendingStickerBookBannerIds, <String>['rainbow']);
    });

    test(
      'multiple thresholds crossed together announce together once',
      () async {
        SharedPreferences.setMockInitialValues(<String, Object>{});
        final ProgressService progress = ProgressService();
        await progress.init();

        expect(
          await progress.addStars(AppConstants.gameWords, count: 10),
          <String>['sun', 'rainbow', 'starfish'],
        );
        expect(progress.consumeStickerBookBannerIds(), <String>[
          'sun',
          'rainbow',
          'starfish',
        ]);
        expect(await progress.addStars(AppConstants.gameWords), isEmpty);
        expect(progress.pendingStickerBookBannerIds, isEmpty);
      },
    );

    test(
      'existing unlocked stickers do not burst on upgrade/restart',
      () async {
        SharedPreferences.setMockInitialValues(<String, Object>{
          'lwa_total_stars': 10,
          'lwa_stickers_unlocked': <String>['sun', 'rainbow', 'starfish'],
        });
        final ProgressService progress = ProgressService();
        await progress.init();

        expect(progress.pendingStickerBookBannerIds, isEmpty);
        expect(progress.consumeStickerBookBannerIds(), isEmpty);
        expect(await progress.addStars(AppConstants.gameListen), isEmpty);
        expect(progress.pendingStickerBookBannerIds, isEmpty);

        // A fresh service over the same preferences simulates restart.
        final ProgressService restarted = ProgressService();
        await restarted.init();
        expect(restarted.pendingStickerBookBannerIds, isEmpty);
        expect(await restarted.addStars(AppConstants.gameListen), isEmpty);
      },
    );

    test(
      'reset clears announcement state for a future genuine unlock',
      () async {
        SharedPreferences.setMockInitialValues(<String, Object>{});
        final ProgressService progress = ProgressService();
        await progress.init();

        expect(await progress.addStars(AppConstants.gameDiscovery), <String>[
          'sun',
        ]);
        expect(progress.consumeStickerBookBannerIds(), <String>['sun']);

        await progress.resetProgress();
        expect(progress.totalStars, 0);
        expect(progress.unlockedStickers, isEmpty);
        expect(progress.pendingStickerBookBannerIds, isEmpty);

        expect(await progress.addStars(AppConstants.gameDiscovery), <String>[
          'sun',
        ]);
        expect(progress.pendingStickerBookBannerIds, <String>['sun']);
      },
    );
  });

  testWidgets('Sticker Book banner shows only matching new sticker art once', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    SharedPreferences.setMockInitialValues(<String, Object>{});
    final SettingsService settings = SettingsService();
    final ProgressService progress = ProgressService();
    await settings.init();
    await progress.init();
    await progress.addStars(AppConstants.gameAbc, count: 10);

    Widget book() {
      return MultiProvider(
        providers: [
          ChangeNotifierProvider<SettingsService>.value(value: settings),
          ChangeNotifierProvider<ProgressService>.value(value: progress),
          ChangeNotifierProvider<AudioService>.value(
            value: _SilentAudioService(),
          ),
        ],
        child: const MaterialApp(home: StickerBookScreen()),
      );
    }

    await tester.pumpWidget(book());
    await tester.pump();
    await tester.pump();

    expect(
      find.text('New stickers: Sunny Sun • Rainbow • Starfish!'),
      findsOneWidget,
    );
    expect(find.text('NEW!'), findsNWidgets(3));
    // The specific new-sticker banner contains no Finn at all, so Finn
    // cannot appear beside Starfish or any other sticker there.
    expect(find.byType(MascotWidget), findsNothing);
    final List<String> imageAssets = tester
        .widgetList<Image>(find.byType(Image))
        .map((image) => (image.image as AssetImage).assetName)
        .toList();
    expect(
      imageAssets,
      contains('assets/images/stickers/sticker_starfish.png'),
    );
    expect(imageAssets.where((path) => path.contains('/mascot/')), isEmpty);

    // Leaving and re-entering must not re-announce the same unlocks.
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
    await tester.pumpWidget(book());
    await tester.pump();
    await tester.pump();

    expect(find.textContaining('New sticker'), findsNothing);
    expect(find.text('NEW!'), findsNothing);
    expect(tester.takeException(), isNull);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
  });

  testWidgets('all-collected message only follows the final new unlock', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    SharedPreferences.setMockInitialValues(<String, Object>{});
    final SettingsService settings = SettingsService();
    final ProgressService progress = ProgressService();
    await settings.init();
    await progress.init();
    await progress.addStars(AppConstants.gameWords, count: 50);

    Widget book() {
      return MultiProvider(
        providers: [
          ChangeNotifierProvider<SettingsService>.value(value: settings),
          ChangeNotifierProvider<ProgressService>.value(value: progress),
          ChangeNotifierProvider<AudioService>.value(
            value: _SilentAudioService(),
          ),
        ],
        child: const MaterialApp(home: StickerBookScreen()),
      );
    }

    await tester.pumpWidget(book());
    await tester.pump();
    await tester.pump();
    expect(find.textContaining('Big Heart'), findsWidgets);
    expect(find.text('You collected them all! Amazing!'), findsOneWidget);
    expect(find.byType(MascotWidget), findsNothing);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
    await tester.pumpWidget(book());
    await tester.pump();
    await tester.pump();
    expect(find.text('You collected them all! Amazing!'), findsNothing);
    expect(find.textContaining('New sticker'), findsNothing);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
  });
}
