// ignore_for_file: deprecated_member_use
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:little_words_adventure/data/words_data.dart';
import 'package:little_words_adventure/screens/sticker_book.dart';
import 'package:little_words_adventure/services/audio/audio_service.dart';
import 'package:little_words_adventure/services/audio/tts_service.dart';
import 'package:little_words_adventure/services/progress/progress_service.dart';
import 'package:little_words_adventure/services/progress/settings_service.dart';
import 'package:little_words_adventure/utils/app_assets.dart';
import 'package:little_words_adventure/utils/app_colors.dart';
import 'package:little_words_adventure/widgets/game_bits.dart';
import 'package:little_words_adventure/widgets/mascot_widget.dart';
import 'package:little_words_adventure/widgets/page_transitions.dart';
import 'package:little_words_adventure/widgets/pressable_scale.dart';
import 'package:little_words_adventure/widgets/star_burst.dart';

class _RecordingAudioService extends AudioService {
  final List<String> spoken = <String>[];
  int pops = 0;
  int stars = 0;

  @override
  Future<void> speak(String text, {String language = 'en-US'}) async =>
      spoken.add(text);

  @override
  Future<void> playPop() async => pops += 1;

  @override
  Future<void> playStar() async => stars += 1;

  @override
  void clearPendingSpeech() {}
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('Letter Lagoon phrasing', () {
    test('all 26 letters use clean helper and spoken phrasing', () {
      expect(alphabetWords, hasLength(26));
      const List<String> banned = <String>[
        'duh',
        'buh',
        'guh',
        'kuh',
        'puh',
        'tuh',
        'juh',
        'huh',
        'kwuh',
        'wuh',
        'yuh',
        'fff',
        'lll',
        'mmm',
        'nnn',
        'rrr',
        'sss',
        'vvv',
        'zzz',
        '/',
      ];
      for (final letterWord in alphabetWords) {
        expect(
          letterWord.helperText,
          '${letterWord.letter} is for ${letterWord.word}',
        );
        expect(letterWord.sequenceSegments, <String>[
          letterWord.soundText,
          '${letterWord.letter}.',
          '${letterWord.word}.',
        ]);
        expect(letterWord.spokenPhrase, letterWord.sequenceSegments.join(' '));
        for (final String fragment in banned) {
          expect(
            letterWord.helperText.toLowerCase(),
            isNot(contains(fragment)),
            reason: '${letterWord.letter} helper contains $fragment',
          );
          expect(
            letterWord.spokenPhrase.toLowerCase(),
            isNot(contains(fragment)),
            reason: '${letterWord.letter} spoken phrase contains $fragment',
          );
          expect(
            letterWord.soundText.toLowerCase(),
            isNot(contains(fragment)),
            reason: '${letterWord.letter} sound cue contains $fragment',
          );
        }
      }
    });
  });

  group('offline asset manifest', () {
    test('manifest and referenced assets exist and are declared', () {
      final String pubspec = File('pubspec.yaml').readAsStringSync();
      for (final String directory in <String>[
        'assets/images/mascot/',
        'assets/images/words/',
        'assets/images/islands/',
        'assets/images/stickers/',
        'assets/audio/sfx/',
      ]) {
        expect(pubspec, contains('- $directory'));
      }

      for (final String path in AppAssets.allImages) {
        expect(File(path).existsSync(), isTrue, reason: 'Missing $path');
      }
      for (final String path in AppAssets.sfx) {
        expect(
          File('assets/$path').existsSync(),
          isTrue,
          reason: 'Missing assets/$path',
        );
      }

      final RegExp assetPattern = RegExp(
        r"assets/(?:images|audio)/[A-Za-z0-9_./-]+\.(?:png|mp3)",
      );
      final Set<String> referenced = <String>{};
      for (final FileSystemEntity entity in Directory(
        'lib',
      ).listSync(recursive: true)) {
        if (entity is! File || !entity.path.endsWith('.dart')) continue;
        final String source = entity.readAsStringSync();
        referenced.addAll(
          assetPattern.allMatches(source).map((match) => match.group(0)!),
        );
        expect(source, isNot(contains('NetworkImage')));
        expect(source, isNot(contains('Image.network')));
        expect(source, isNot(contains('UrlSource')));
        expect(source, isNot(contains('http://')));
        expect(source, isNot(contains('https://')));
      }
      for (final String path in referenced) {
        expect(File(path).existsSync(), isTrue, reason: 'Missing $path');
      }

      final String webIndex = File('web/index.html').readAsStringSync();
      expect(webIndex, isNot(contains('src="http')));
      expect(webIndex, isNot(contains("src='http")));
      expect(webIndex, isNot(contains('href="http')));
      expect(webIndex, isNot(contains("href='http")));
    });
  });

  group('Calm Mode helpers', () {
    test('calm surfaces and accents are softer but still readable', () {
      expect(AppColors.card(true), isNot(AppColors.card(false)));
      expect(AppColors.star(true), isNot(AppColors.star(false)));
      final Color calmAccent = AppColors.calmify(AppColors.lagoon, true);
      expect(calmAccent, isNot(AppColors.lagoon));
      expect(
        AppColors.deep(calmAccent, true).computeLuminance(),
        lessThan(calmAccent.computeLuminance()),
      );
      // Calm island colours are materially less saturated, while their
      // deep companions retain readable contrast for white labels.
      for (final (Color normal, Color calm) in <(Color, Color)>[
        (AppColors.lagoon, AppColors.lagoonCalm),
        (AppColors.woods, AppColors.woodsCalm),
        (AppColors.lake, AppColors.lakeCalm),
        (AppColors.cove, AppColors.coveCalm),
      ]) {
        expect(
          HSLColor.fromColor(calm).saturation,
          lessThan(HSLColor.fromColor(normal).saturation - 0.08),
        );
        expect(AppColors.deep(calm, true).computeLuminance(), lessThan(0.22));
      }
      expect(gentleDuration(1000, true), const Duration(milliseconds: 1650));
      expect(gentleDuration(1000, false), const Duration(milliseconds: 1000));
      expect(TtsService.calmSpeechRate, lessThan(TtsService.normalSpeechRate));
      expect(TtsService.calmPitch, lessThan(TtsService.normalPitch));
      expect(TtsService.calmVolume, lessThan(TtsService.normalVolume));
      final GentlePageRoute<void> calmRoute = GentlePageRoute<void>(
        page: const SizedBox.shrink(),
        calm: true,
      );
      expect(calmRoute.transitionDuration, const Duration(milliseconds: 560));
      expect(
        calmRoute.reverseTransitionDuration,
        const Duration(milliseconds: 560),
      );
    });

    testWidgets('calm celebration is static and shows sticker notice', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: Stack(
              children: [
                CelebrationOverlay(
                  praise: 'Awesome!',
                  calm: true,
                  stickerIds: <String>['sun'],
                ),
              ],
            ),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 550));

      expect(find.byType(StarBurst), findsNothing);
      expect(find.byIcon(Icons.star_rounded), findsOneWidget);
      expect(find.text('New sticker!'), findsOneWidget);
      expect(find.text('Sunny Sun'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });

  testWidgets('PressableScale is tactile normally and gentler in Calm Mode', (
    WidgetTester tester,
  ) async {
    int taps = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Center(
            child: PressableScale(
              onTap: () => taps += 1,
              child: const SizedBox(width: 120, height: 120),
            ),
          ),
        ),
      ),
    );

    TestGesture gesture = await tester.startGesture(
      tester.getCenter(find.byType(PressableScale)),
    );
    await tester.pump(const Duration(milliseconds: 160));
    AnimatedScale scale = tester.widget<AnimatedScale>(
      find.byType(AnimatedScale),
    );
    expect(scale.scale, closeTo(0.96, 0.001));
    await gesture.up();
    await tester.pump();
    expect(taps, 1);

    final SettingsService settings = SettingsService();
    await settings.setCalmMode(true);
    await tester.pumpWidget(
      ChangeNotifierProvider<SettingsService>.value(
        value: settings,
        child: MaterialApp(
          home: Scaffold(
            body: Center(
              child: PressableScale(
                onTap: () {},
                child: const SizedBox(width: 120, height: 120),
              ),
            ),
          ),
        ),
      ),
    );
    gesture = await tester.startGesture(
      tester.getCenter(find.byType(PressableScale)),
    );
    await tester.pump(const Duration(milliseconds: 260));
    scale = tester.widget<AnimatedScale>(find.byType(AnimatedScale));
    expect(scale.scale, closeTo(0.99, 0.001));
    await gesture.up();
    await tester.pump();
  });

  testWidgets('Finn greeting uses waving art then returns to happy', (
    WidgetTester tester,
  ) async {
    final SettingsService settings = SettingsService();
    await tester.pumpWidget(
      ChangeNotifierProvider<SettingsService>.value(
        value: settings,
        child: const MaterialApp(
          home: Scaffold(
            body: Center(
              child: MascotWidget(size: 120, motion: MascotMotion.greeting),
            ),
          ),
        ),
      ),
    );
    await tester.pump();

    Image image = tester.widget<Image>(find.byType(Image).first);
    expect(
      (image.image as AssetImage).assetName,
      'assets/images/mascot/finn_encourage.png',
    );

    await tester.pump(const Duration(milliseconds: 1000));
    await tester.pump(const Duration(milliseconds: 220));
    image = tester.widget<Image>(find.byType(Image).last);
    expect(
      (image.image as AssetImage).assetName,
      'assets/images/mascot/finn_happy.png',
    );
    expect(tester.takeException(), isNull);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
  });

  testWidgets('sticker taps speak unlocked names and encourage locked taps', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    SharedPreferences.setMockInitialValues(<String, Object>{
      'lwa_total_stars': 1,
      'lwa_stickers_unlocked': <String>['sun'],
    });
    final SettingsService settings = SettingsService();
    final ProgressService progress = ProgressService();
    final _RecordingAudioService audio = _RecordingAudioService();
    await settings.init();
    await progress.init();

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider<SettingsService>.value(value: settings),
          ChangeNotifierProvider<ProgressService>.value(value: progress),
          ChangeNotifierProvider<AudioService>.value(value: audio),
        ],
        child: const MaterialApp(home: StickerBookScreen()),
      ),
    );
    await tester.pump();
    await tester.pump();
    expect(find.textContaining('New sticker'), findsNothing);
    expect(find.text('NEW!'), findsNothing);

    await tester.tap(find.text('Sunny Sun'));
    await tester.pump();
    expect(audio.stars, 1);
    expect(audio.spoken, contains('Sunny Sun!'));

    await tester.tap(find.text('???').first);
    await tester.pump();
    expect(audio.pops, 1);
    expect(audio.spoken, contains('Keep playing to unlock a sticker!'));
    expect(tester.takeException(), isNull);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
  });
}
