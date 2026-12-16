// ignore_for_file: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:little_words_adventure/data/words_data.dart';
import 'package:little_words_adventure/screens/abc_playground.dart';
import 'package:little_words_adventure/services/audio/audio_service.dart';
import 'package:little_words_adventure/services/audio/speech_queue.dart';
import 'package:little_words_adventure/services/progress/progress_service.dart';
import 'package:little_words_adventure/services/progress/settings_service.dart';

class _SequenceCall {
  _SequenceCall(this.segments, this.onStage, this.onFinished);

  final List<String> segments;
  final SpeechStageCallback? onStage;
  final SpeechSequenceFinished? onFinished;
}

class _RecordingAudioService extends AudioService {
  final List<_SequenceCall> sequences = <_SequenceCall>[];
  final List<String> spoken = <String>[];

  @override
  Future<void> speak(String text, {String language = 'en-US'}) async =>
      spoken.add(text);

  @override
  Future<bool> speakSequence(
    List<String> segments, {
    String language = 'en-US',
    SpeechStageCallback? onStage,
    SpeechSequenceFinished? onFinished,
  }) async {
    sequences.add(
      _SequenceCall(List<String>.of(segments), onStage, onFinished),
    );
    return true;
  }

  @override
  Future<void> playPop() async {}

  @override
  void clearPendingSpeech() {}
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('Letter Lagoon sound mappings', () {
    test('all 26 letters have ordered clean sequence segments', () {
      expect(alphabetWords, hasLength(26));
      expect(
        alphabetWords.map((letterWord) => letterWord.letter).join(),
        'ABCDEFGHIJKLMNOPQRSTUVWXYZ',
      );
      const List<String> banned = <String>[
        'duh',
        'buh',
        'guh',
        'kuh',
        'puh',
        'tuh',
        'juh',
        'kwuh',
        '/',
      ];
      for (final letterWord in alphabetWords) {
        expect(letterWord.sequenceSegments, <String>[
          letterWord.soundText,
          '${letterWord.letter}.',
          '${letterWord.word}.',
        ]);
        expect(letterWord.helperText, isNot(contains(letterWord.soundText)));
        for (final String fragment in banned) {
          expect(
            letterWord.soundText.toLowerCase(),
            isNot(contains(fragment)),
            reason: '${letterWord.letter} sound contains $fragment',
          );
        }
      }

      final Map<String, List<String>> byLetter = <String, List<String>>{
        for (final letterWord in alphabetWords)
          letterWord.letter: letterWord.sequenceSegments,
      };
      expect(byLetter['A'], <String>['Ah, ah.', 'A.', 'Apple.']);
      expect(byLetter['D'], <String>['Da, da.', 'D.', 'Dog.']);
      expect(byLetter['Q'], <String>['Kwa, kwa.', 'Q.', 'Queen.']);
      expect(byLetter['X'], <String>['Za, za.', 'X.', 'Xylophone.']);
      expect(byLetter['I'], <String>['Eye, eye.', 'I.', 'Ice cream.']);
      expect(byLetter['U'], <String>['Uh, uh.', 'U.', 'Umbrella.']);
    });

    test('Calm sequence pacing is slower than normal', () {
      expect(
        AudioService.calmSequencePause,
        greaterThan(AudioService.normalSequencePause),
      );
    });
  });

  testWidgets(
    'stage highlights move sound to letter to example and replay works',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      SharedPreferences.setMockInitialValues(<String, Object>{});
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
          child: const MaterialApp(home: AbcPlaygroundScreen()),
        ),
      );
      await tester.pump();

      Color borderColor(String key) {
        final AnimatedContainer container = tester.widget<AnimatedContainer>(
          find.byKey(ValueKey<String>(key)),
        );
        final BoxDecoration decoration =
            container.foregroundDecoration! as BoxDecoration;
        return decoration.border!.top.color;
      }

      // Tapping the hero/example card replays the selected letter.
      await tester.tap(
        find.byKey(const ValueKey<String>('letter-hero-replay')),
      );
      await tester.pump();
      expect(audio.sequences, hasLength(1));
      expect(audio.sequences.single.segments, <String>[
        'Ah, ah.',
        'A.',
        'Apple.',
      ]);

      final _SequenceCall call = audio.sequences.single;
      call.onStage!(0);
      await tester.pump();
      expect(find.text('Listen…'), findsOneWidget);
      expect(borderColor('letter-sound-highlight'), isNot(Colors.transparent));
      expect(borderColor('letter-name-highlight'), Colors.transparent);
      expect(borderColor('letter-example-highlight'), Colors.transparent);

      call.onStage!(1);
      await tester.pump();
      expect(borderColor('letter-sound-highlight'), Colors.transparent);
      expect(borderColor('letter-name-highlight'), isNot(Colors.transparent));
      expect(borderColor('letter-example-highlight'), Colors.transparent);

      call.onStage!(2);
      await tester.pump();
      expect(borderColor('letter-name-highlight'), Colors.transparent);
      expect(
        borderColor('letter-example-highlight'),
        isNot(Colors.transparent),
      );

      call.onFinished!(true);
      await tester.pump();
      expect(borderColor('letter-example-highlight'), Colors.transparent);
      expect(find.text('A is for Apple'), findsWidgets);

      // Tapping the active letter tile also replays the full sequence.
      await tester.tap(
        find.byWidgetPredicate(
          (Widget widget) =>
              widget is Semantics &&
              widget.properties.label == 'Letter A, hear its sound and Apple',
        ),
      );
      await tester.pump();
      expect(audio.sequences, hasLength(2));
      expect(audio.sequences.last.segments, audio.sequences.first.segments);

      // Muting clears the visible highlight immediately.
      audio.sequences.last.onStage!(0);
      await tester.pump();
      expect(borderColor('letter-sound-highlight'), isNot(Colors.transparent));
      await settings.setSoundOn(false);
      await tester.pump();
      expect(borderColor('letter-sound-highlight'), Colors.transparent);
      audio.sequences.last.onFinished!(false);
      await tester.pump();

      expect(tester.takeException(), isNull);
      await tester.pump(const Duration(milliseconds: 650));
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
    },
  );
}
