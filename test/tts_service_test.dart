// Tests for the web-robustness behaviour of TtsService, added
// after Mahmoud's 2026-12-16 retest: the hear game's number
// prompt was still silent on his device while tap-driven Arabic
// speech (counting) worked. The failure modes live in the web
// speech engine — utterances dropped with no event, voice lists
// that load late, setLanguage reporting success with no matching
// voice — so a fake engine reproduces them deterministically:
//
// * an utterance that never starts is cancelled and re-issued
//   exactly once;
// * an utterance that starts is never duplicated;
// * Arabic requests select a real Arabic voice (ar-EG request
//   landing on an ar-SA voice) and only cache confirmed choices;
// * warm-up speaks a silent unlock utterance and restores the
//   volume, and never interrupts real speech.

import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:little_words_adventure/services/audio/tts_service.dart';

class _FakeTtsEngine implements TtsEngine {
  final List<String> spokenTexts = <String>[];
  final List<String> languagesSet = <String>[];
  final List<Map<String, String>> voicesSet = <Map<String, String>>[];
  final List<double> volumesSet = <double>[];
  int stopCalls = 0;
  int getVoicesCalls = 0;

  /// Voice list returned by [getVoices]; tests mutate it to
  /// simulate late-loading web voices.
  List<Map<String, String>> voices = <Map<String, String>>[
    <String, String>{'name': 'English Voice', 'locale': 'en-US'},
    <String, String>{'name': 'Arabic Voice', 'locale': 'ar-SA'},
  ];

  /// Behaviour of the next [speak] calls: whether the start event
  /// fires and whether the utterance completes on its own.
  bool startOnSpeak = true;
  bool completeOnSpeak = true;

  VoidCallback? _startHandler;
  VoidCallback? _completionHandler;
  VoidCallback? _cancelHandler;

  @override
  void setStartHandler(VoidCallback callback) => _startHandler = callback;

  @override
  void setCompletionHandler(VoidCallback callback) =>
      _completionHandler = callback;

  @override
  void setCancelHandler(VoidCallback callback) => _cancelHandler = callback;

  @override
  void setErrorHandler(void Function(dynamic message) callback) {}

  @override
  Future<dynamic> awaitSpeakCompletion(bool awaitCompletion) async => 1;

  @override
  Future<dynamic> setLanguage(String language) async {
    languagesSet.add(language);
    return 1;
  }

  @override
  Future<dynamic> setVoice(Map<String, String> voice) async {
    voicesSet.add(voice);
    return 1;
  }

  @override
  Future<dynamic> getVoices() async {
    getVoicesCalls += 1;
    return voices;
  }

  @override
  Future<dynamic> setSpeechRate(double rate) async => 1;

  @override
  Future<dynamic> setPitch(double pitch) async => 1;

  @override
  Future<dynamic> setVolume(double volume) async {
    volumesSet.add(volume);
    return 1;
  }

  @override
  Future<dynamic> speak(String text) {
    spokenTexts.add(text);
    if (startOnSpeak) {
      scheduleMicrotask(() => _startHandler?.call());
    }
    if (completeOnSpeak) {
      scheduleMicrotask(() => _completionHandler?.call());
      return Future<dynamic>.value(1);
    }
    // Dropped utterance: no start, no end, future never completes
    // (the queue's timeout would eventually stop it).
    return Completer<dynamic>().future;
  }

  @override
  Future<dynamic> stop() async {
    stopCalls += 1;
    _cancelHandler?.call();
    return 1;
  }
}

void main() {
  group('TtsService web robustness', () {
    late _FakeTtsEngine engine;
    late TtsService tts;

    setUp(() async {
      engine = _FakeTtsEngine();
      tts = TtsService(
        engine: engine,
        startTimeout: const Duration(milliseconds: 60),
        voicePollInterval: const Duration(milliseconds: 1),
        voicePollAttempts: 3,
      );
      await tts.init();
      engine.spokenTexts.clear();
      engine.languagesSet.clear();
      engine.voicesSet.clear();
      engine.volumesSet.clear();
      engine.stopCalls = 0;
      engine.getVoicesCalls = 0;
    });

    test('an utterance that starts is spoken exactly once', () async {
      await tts.speakAndWait('دوس على رقم خمسة', 'ar-EG');
      expect(engine.spokenTexts, <String>['دوس على رقم خمسة']);
      expect(engine.stopCalls, 0);
    });

    test('a dropped utterance is cancelled and re-issued once', () async {
      // First attempt: browser drops it (no start, no end).
      engine.startOnSpeak = false;
      engine.completeOnSpeak = false;
      final Future<void> speaking = tts.speakAndWait('دوس على رقم خمسة', 'ar-EG');
      // The engine recovers before the 60ms start timeout expires,
      // so the re-issued utterance lands on a healthy engine.
      await Future<void>.delayed(const Duration(milliseconds: 40));
      engine.startOnSpeak = true;
      engine.completeOnSpeak = true;
      await speaking.timeout(const Duration(seconds: 2));
      expect(engine.spokenTexts, <String>[
        'دوس على رقم خمسة',
        'دوس على رقم خمسة',
      ]);
      expect(engine.stopCalls, 1);
    });

    test('a dropped utterance is retried only once', () async {
      engine.startOnSpeak = false;
      engine.completeOnSpeak = false;
      final Future<void> speaking = tts.speakAndWait('دوس على رقم خمسة', 'ar-EG');
      await Future<void>.delayed(const Duration(milliseconds: 90));
      // Second attempt also drops; stop() releases it via the
      // cancel handler the way the queue timeout would.
      await engine.stop();
      await speaking.timeout(const Duration(seconds: 2));
      expect(engine.spokenTexts, hasLength(2));
    });

    test('ar-EG request selects the available Arabic voice', () async {
      await tts.speakAndWait('دوس على رقم خمسة', 'ar-EG');
      expect(engine.voicesSet, <Map<String, String>>[
        <String, String>{'name': 'Arabic Voice', 'locale': 'ar-SA'},
      ]);
      expect(engine.languagesSet, contains('ar-SA'));

      // Confirmed selection is cached: no voice re-fetch.
      final int fetches = engine.getVoicesCalls;
      await tts.speakAndWait('دوس على رقم سبعة', 'ar-EG');
      expect(engine.getVoicesCalls, fetches);
      expect(engine.voicesSet, hasLength(1));
    });

    test('late-loading voices are picked up by the next speak', () async {
      // Voice list not loaded yet: selection cannot confirm, but
      // speech still goes out with a language request.
      engine.voices = <Map<String, String>>[];
      await tts.speakAndWait('دوس على رقم خمسة', 'ar-EG');
      expect(engine.voicesSet, isEmpty);
      expect(engine.languagesSet, contains('ar-EG'));
      expect(engine.spokenTexts, <String>['دوس على رقم خمسة']);

      // Voices arrive; the next speak selects the Arabic voice
      // instead of trusting the earlier unconfirmed attempt.
      engine.voices = <Map<String, String>>[
        <String, String>{'name': 'Arabic Voice', 'locale': 'ar-SA'},
      ];
      await tts.speakAndWait('دوس على رقم سبعة', 'ar-EG');
      expect(engine.voicesSet, <Map<String, String>>[
        <String, String>{'name': 'Arabic Voice', 'locale': 'ar-SA'},
      ]);
    });

    test('warm-up speaks silently and restores the volume', () async {
      await tts.warmUp('ar-EG');
      expect(engine.spokenTexts, <String>['أهلا']);
      expect(engine.volumesSet.first, 0.0);
      expect(engine.volumesSet.last, TtsService.normalVolume);
      expect(engine.stopCalls, 1);
    });

    test('warm-up never interrupts speech in progress', () async {
      engine.completeOnSpeak = false; // utterance stays "playing"
      final Future<void> speaking = tts.speakAndWait('دوس على رقم خمسة', 'ar-EG');
      await Future<void>.delayed(const Duration(milliseconds: 20));
      await tts.warmUp('ar-EG');
      expect(engine.spokenTexts, <String>['دوس على رقم خمسة']);
      await engine.stop();
      await speaking.timeout(const Duration(seconds: 2));
    });
  });
}
