// Unit tests for the TTS text sanitizer.
//
// Regression context (2026-12-16): on the web, the voice read
// punctuation aloud by name — every "!" in a praise string came
// out as "exclamation point", several times in a row. These tests
// pin the contract that only speakable characters reach the
// speech engine.

import 'package:flutter_test/flutter_test.dart';
import 'package:little_words_adventure/services/audio/speech_text.dart';

void main() {
  group('sanitizeSpeechText', () {
    test('strips exclamation marks from Arabic praise', () {
      expect(sanitizeSpeechText('برافو عليك!'), 'برافو عليك');
      expect(sanitizeSpeechText('أحسنت!!!'), 'أحسنت');
      // Praise + answer combined, as _correctSpeech builds it:
      // two "!" must not survive.
      expect(
        sanitizeSpeechText('برافو عليك! الرقم خمسة!'),
        'برافو عليك الرقم خمسة',
      );
    });

    test('strips Arabic question marks and commas from prompts', () {
      expect(sanitizeSpeechText('ايه الرقم الناقص؟'), 'ايه الرقم الناقص');
      expect(
        sanitizeSpeechText('تلاتة زائد اتنين يساوي كام؟'),
        'تلاتة زائد اتنين يساوي كام',
      );
      expect(
        sanitizeSpeechText('حاول مرة تانية، انت تقدر!'),
        'حاول مرة تانية انت تقدر',
      );
    });

    test('keeps Arabic letters, shadda, and Eastern digits', () {
      expect(sanitizeSpeechText('يلّا نلعب'), 'يلّا نلعب');
      expect(sanitizeSpeechText('دوس على رقم خمسة'), 'دوس على رقم خمسة');
      expect(sanitizeSpeechText('الرقم ٥'), 'الرقم ٥');
    });

    test('strips English punctuation but keeps apostrophes', () {
      expect(sanitizeSpeechText('Find the Cat!'), 'Find the Cat');
      expect(sanitizeSpeechText('Can you find A?'), 'Can you find A');
      expect(
        sanitizeSpeechText('Try again! You can do it!'),
        'Try again You can do it',
      );
      expect(
        sanitizeSpeechText("Let's discover colors and shapes!"),
        "Let's discover colors and shapes",
      );
    });

    test('symbols-only strings become empty (say nothing)', () {
      expect(sanitizeSpeechText('!!!'), '');
      expect(sanitizeSpeechText('⭐⭐⭐'), '');
      expect(sanitizeSpeechText('✕؟!'), '');
      expect(sanitizeSpeechText('👇'), '');
      expect(sanitizeSpeechText('   '), '');
    });

    test('removes emoji and operators embedded in text', () {
      expect(sanitizeSpeechText('عدّ التفاح 🍎'), 'عدّ التفاح');
      expect(sanitizeSpeechText('٣ + ٢'), '٣ ٢');
      expect(sanitizeSpeechText('برافو ⭐'), 'برافو');
    });

    test('collapses whitespace left by removed punctuation', () {
      expect(sanitizeSpeechText('برافو!  خلصت   اللعبة!'), 'برافو خلصت اللعبة');
      expect(sanitizeSpeechText('  Awesome!  '), 'Awesome');
    });

    test('is idempotent', () {
      const String raw = 'برافو عليك! الرقم خمسة!';
      final String once = sanitizeSpeechText(raw);
      expect(sanitizeSpeechText(once), once);
    });
  });
}
