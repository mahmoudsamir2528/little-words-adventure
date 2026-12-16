// Regression tests for the Numbers Island sound bugs reported
// 2026-12-16:
//
// 1. The hear game (اسمع الرقم واختاره) produced no sound — its
//    prompt could be silently dropped from the speech queue before
//    it ever played. The game must speak its prompt on open, on
//    speaker-button tap, after a wrong tap, and on round change.
// 2. The voice kept saying "exclamation point" — punctuation in
//    spoken strings was read aloud by name. No spoken string may
//    contain punctuation or symbols.
// 3. Round 2 (same day): the prompt was STILL silent on Mahmoud's
//    device while tap-driven counting speech worked — the prompt
//    was issued from a timer, outside any user gesture, where web
//    browsers drop utterances silently. The prompt must now be
//    spoken immediately on open as an essential (undroppable)
//    utterance, and opening a game must warm the speech engine
//    up inside the tap.
//
// A recording AudioService stands in for the platform TTS; it
// applies the same sanitizer the real service applies, so these
// tests observe exactly what the speech engine would receive.

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:little_words_adventure/data/numbers_data.dart';
import 'package:little_words_adventure/screens/numbers_island.dart';
import 'package:little_words_adventure/services/audio/audio_service.dart';
import 'package:little_words_adventure/services/audio/speech_queue.dart';
import 'package:little_words_adventure/services/audio/speech_text.dart';
import 'package:little_words_adventure/services/progress/progress_service.dart';
import 'package:little_words_adventure/services/progress/settings_service.dart';

class _RecordingAudioService extends AudioService {
  final List<String> spoken = <String>[];
  final List<String> spokenPraise = <String>[];
  final List<String> spokenEssential = <String>[];
  final List<String> warmUps = <String>[];

  @override
  Future<void> speak(
    String text, {
    String language = defaultSpeechLanguage,
  }) async {
    final String clean = sanitizeSpeechText(text);
    if (clean.isNotEmpty) spoken.add(clean);
  }

  @override
  Future<void> speakEssential(
    String text, {
    String language = defaultSpeechLanguage,
  }) async {
    final String clean = sanitizeSpeechText(text);
    if (clean.isNotEmpty) {
      spoken.add(clean);
      spokenEssential.add(clean);
    }
  }

  @override
  void warmUpSpeech({String language = defaultSpeechLanguage}) {
    warmUps.add(language);
  }

  @override
  Future<void> speakPraise(
    String text, {
    String language = defaultSpeechLanguage,
  }) async {
    final String clean = sanitizeSpeechText(text);
    if (clean.isNotEmpty) spokenPraise.add(clean);
  }

  @override
  Future<bool> speakSequence(
    List<String> segments, {
    String language = defaultSpeechLanguage,
    SpeechStageCallback? onStage,
    SpeechSequenceFinished? onFinished,
  }) async {
    for (int i = 0; i < segments.length; i++) {
      onStage?.call(i);
      final String clean = sanitizeSpeechText(segments[i]);
      if (clean.isNotEmpty) spoken.add(clean);
    }
    onFinished?.call(true);
    return true;
  }

  @override
  Future<void> playPop() async {}

  @override
  Future<void> playStar() async {}

  @override
  Future<void> playCheer() async {}

  @override
  Future<void> playStickerUnlock() async {}
}

/// Eastern Arabic numeral string → int value.
int _valueOf(String eastern) {
  int value = 0;
  for (final int rune in eastern.runes) {
    value = value * 10 + (rune - 0x0660);
  }
  return value;
}

void main() {
  Future<_RecordingAudioService> pumpHearGame(WidgetTester tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    SharedPreferences.setMockInitialValues(<String, Object>{});
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
          SystemChannels.platform,
          (MethodCall call) async => null,
        );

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
        child: const MaterialApp(
          home: NumbersGameScreen(kind: NumberGameKind.hear),
        ),
      ),
    );
    await tester.pump();
    return audio;
  }

  Finder numeralCards() {
    // Choice cards only: pure Eastern numerals with a playable
    // value (١–٢٠). This excludes decorative numerals such as the
    // hero banner's ١٢٣.
    return find.byWidgetPredicate(
      (Widget w) =>
          w is Text &&
          w.data != null &&
          RegExp(r'^[٠-٩]+$').hasMatch(w.data!) &&
          _valueOf(w.data!) >= 1 &&
          _valueOf(w.data!) <= 20,
    );
  }

  /// The correct value, parsed from the prompt Finn spoke.
  int correctValueFromPrompt(_RecordingAudioService audio) {
    final String prompt = audio.spoken.lastWhere(
      (String s) => s.contains('دوس على رقم'),
    );
    final String name = prompt.split('دوس على رقم').last.trim();
    final int value = numberNamesAr.indexOf(name);
    expect(value, greaterThan(0), reason: 'prompt was: $prompt');
    return value;
  }

  Future<void> tapChoiceWithValue(WidgetTester tester, int value) async {
    final Finder cards = numeralCards();
    for (int i = 0; i < cards.evaluate().length; i++) {
      final Text text = tester.widget<Text>(cards.at(i));
      if (_valueOf(text.data!) == value) {
        await tester.ensureVisible(cards.at(i));
        // Let the scroll settle so the tap lands on the card.
        await tester.pump(const Duration(milliseconds: 350));
        await tester.tap(cards.at(i), warnIfMissed: false);
        await tester.pump(const Duration(milliseconds: 100));
        return;
      }
    }
    fail('No choice card with value $value');
  }

  Future<void> tapWrongChoice(
    WidgetTester tester,
    _RecordingAudioService audio,
  ) async {
    final int correct = correctValueFromPrompt(audio);
    final Finder cards = numeralCards();
    for (int i = 0; i < cards.evaluate().length; i++) {
      final Text text = tester.widget<Text>(cards.at(i));
      final int value = _valueOf(text.data!);
      if (value != correct) {
        await tapChoiceWithValue(tester, value);
        return;
      }
    }
    fail('No wrong choice available');
  }

  void expectNoPunctuationSpoken(_RecordingAudioService audio) {
    for (final String s in <String>[...audio.spoken, ...audio.spokenPraise]) {
      expect(s, isNot(contains('!')), reason: 'spoken: $s');
      expect(s, isNot(contains('؟')), reason: 'spoken: $s');
      expect(s, isNot(contains('?')), reason: 'spoken: $s');
      expect(s, isNot(contains('⭐')), reason: 'spoken: $s');
    }
  }

  testWidgets('hear game speaks its prompt on open and on speaker tap', (
    WidgetTester tester,
  ) async {
    final _RecordingAudioService audio = await pumpHearGame(tester);

    // The first prompt is spoken immediately on open (no timer),
    // as an essential utterance praise cannot swallow.
    expect(
      audio.spoken.where((String s) => s.contains('دوس على رقم')),
      hasLength(1),
      reason: 'spoken so far: ${audio.spoken}',
    );
    expect(
      audio.spokenEssential.where((String s) => s.contains('دوس على رقم')),
      hasLength(1),
    );

    // The speaker button warms the engine up inside the tap and
    // replays the prompt as essential.
    await tester.tap(find.byIcon(Icons.volume_up_rounded).first);
    await tester.pump();
    expect(audio.warmUps, contains(AudioService.arabicLanguage));
    expect(
      audio.spoken.where((String s) => s.contains('دوس على رقم')),
      hasLength(2),
    );
    expect(
      audio.spokenEssential.where((String s) => s.contains('دوس على رقم')),
      hasLength(2),
    );

    expectNoPunctuationSpoken(audio);
    expect(tester.takeException(), isNull);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
  });

  testWidgets('opening a game from the hub warms up Arabic speech', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    SharedPreferences.setMockInitialValues(<String, Object>{});
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
          SystemChannels.platform,
          (MethodCall call) async => null,
        );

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
        child: const MaterialApp(home: NumbersIslandScreen()),
      ),
    );
    await tester.pump();

    // Tapping the hear-game card warms the engine up inside the
    // tap, then the game opens and speaks its prompt at once.
    await tester.tap(find.text('اسمع الرقم واختاره').first);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(audio.warmUps, contains(AudioService.arabicLanguage));
    expect(
      audio.spokenEssential.where((String s) => s.contains('دوس على رقم')),
      hasLength(1),
      reason: 'spoken so far: ${audio.spoken}',
    );
    expect(tester.takeException(), isNull);

    // Let the hub's welcome timer fire (it stays silent while a
    // game is open) so no timer is left pending.
    await tester.pump(const Duration(milliseconds: 700));
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
  });

  testWidgets('wrong tap encourages gently then repeats the number', (
    WidgetTester tester,
  ) async {
    final _RecordingAudioService audio = await pumpHearGame(tester);
    await tester.pump(const Duration(milliseconds: 500));

    await tapWrongChoice(tester, audio);
    await tester.pump();

    // Gentle encouragement was spoken, with no punctuation.
    expect(audio.spokenPraise, isNotEmpty);
    expect(
      numbersTryAgainAr.map(sanitizeSpeechText),
      contains(audio.spokenPraise.last),
    );

    // After the encouragement, the number is spoken again so the
    // child can hear what to look for.
    await tester.pump(const Duration(milliseconds: 1700));
    expect(
      audio.spoken.where((String s) => s.contains('دوس على رقم')),
      hasLength(2),
      reason: 'spoken so far: ${audio.spoken}',
    );

    expectNoPunctuationSpoken(audio);
    expect(tester.takeException(), isNull);

    await tester.pump(const Duration(milliseconds: 500));
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
  });

  testWidgets('correct tap praises cleanly and speaks the next prompt', (
    WidgetTester tester,
  ) async {
    final _RecordingAudioService audio = await pumpHearGame(tester);
    await tester.pump(const Duration(milliseconds: 500));

    final int correct = correctValueFromPrompt(audio);
    await tapChoiceWithValue(tester, correct);
    await tester.pump();

    // Praise arrives after the star chime, naming the number, with
    // no punctuation for the voice to read aloud.
    await tester.pump(const Duration(milliseconds: 1000));
    expect(audio.spokenPraise, isNotEmpty);
    expect(audio.spokenPraise.last, contains('الرقم'));
    expect(audio.spokenPraise.last, contains(numberNameAr(correct)));

    // Round 2 begins and its prompt is spoken.
    await tester.pump(const Duration(milliseconds: 1500));
    expect(find.textContaining('الجولة ٢ من ٥'), findsOneWidget);
    expect(
      audio.spoken.where((String s) => s.contains('دوس على رقم')),
      hasLength(2),
      reason: 'spoken so far: ${audio.spoken}',
    );

    expectNoPunctuationSpoken(audio);
    expect(tester.takeException(), isNull);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
  });
}
