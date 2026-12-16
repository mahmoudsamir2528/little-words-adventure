import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:little_words_adventure/data/numbers_data.dart';

void main() {
  group('arabicNumeral', () {
    test('renders Eastern Arabic numerals', () {
      expect(arabicNumeral(0), '٠');
      expect(arabicNumeral(5), '٥');
      expect(arabicNumeral(9), '٩');
      expect(arabicNumeral(10), '١٠');
      expect(arabicNumeral(13), '١٣');
      expect(arabicNumeral(20), '٢٠');
      expect(arabicNumeral(47), '٤٧');
      expect(arabicNumeral(100), '١٠٠');
    });

    test('never emits Western digits', () {
      for (int value = 0; value <= 99; value++) {
        expect(
          arabicNumeral(value),
          isNot(matches(RegExp(r'[0-9]'))),
          reason: 'value $value',
        );
      }
    });
  });

  group('numberNameAr', () {
    test('covers ٠–٢٠ with spoken names', () {
      expect(numberNamesAr.length, 21);
      for (int value = 0; value <= 20; value++) {
        expect(numberNameAr(value), isNotEmpty, reason: 'value $value');
      }
      expect(numberNameAr(1), 'واحد');
      expect(numberNameAr(5), 'خمسة');
      expect(numberNameAr(10), 'عشرة');
      expect(numberNameAr(20), 'عشرين');
    });
  });

  group('NumberQuestionGenerator', () {
    // Many seeds x every round: the properties below must hold for
    // every single generated question, not just on average.
    final List<NumberQuestion> all = <NumberQuestion>[];
    for (int seed = 0; seed < 60; seed++) {
      final NumberQuestionGenerator generator = NumberQuestionGenerator(
        Random(seed),
      );
      for (final NumberGameKind kind in NumberGameKind.values) {
        for (int round = 1; round <= 5; round++) {
          all.add(generator.generate(kind, round));
        }
      }
    }

    test('generated a broad sample', () {
      expect(all.length, 60 * 5 * 5);
    });

    test('choices are unique and contain the correct value once', () {
      for (final NumberQuestion q in all) {
        expect(q.choices.toSet().length, q.choices.length, reason: '$q');
        expect(
          q.choices.where((int c) => c == q.correctValue).length,
          1,
          reason: '${q.kind} choices ${q.choices} correct ${q.correctValue}',
        );
        expect(q.choices.length, greaterThanOrEqualTo(2));
        expect(q.choices.length, lessThanOrEqualTo(4));
      }
    });

    test('hear: target is the correct value and within round range', () {
      for (int seed = 0; seed < 40; seed++) {
        final NumberQuestionGenerator generator = NumberQuestionGenerator(
          Random(seed),
        );
        for (int round = 1; round <= 5; round++) {
          final NumberQuestion q = generator.generate(
            NumberGameKind.hear,
            round,
          );
          expect(q.correctValue, q.targetNumber);
          expect(q.targetNumber, greaterThanOrEqualTo(1));
          expect(
            q.targetNumber,
            lessThanOrEqualTo(NumberQuestionGenerator.maxNumberForRound(round)),
          );
          if (round <= 3) {
            expect(q.targetNumber, lessThanOrEqualTo(10));
          }
          expect(q.spokenPromptAr, contains(numberNameAr(q.targetNumber!)));
        }
      }
    });

    test('hear: ١١–٢٠ actually appears in later rounds', () {
      final Set<int> lateTargets = <int>{};
      for (int seed = 0; seed < 40; seed++) {
        final NumberQuestionGenerator generator = NumberQuestionGenerator(
          Random(seed),
        );
        for (int round = 4; round <= 5; round++) {
          lateTargets.add(
            generator.generate(NumberGameKind.hear, round).targetNumber!,
          );
        }
      }
      expect(lateTargets.any((int t) => t >= 11 && t <= 20), isTrue);
    });

    test('count: correct value equals the pictured object count', () {
      for (final NumberQuestion q in all.where(
        (NumberQuestion q) => q.kind == NumberGameKind.count,
      )) {
        expect(q.correctValue, q.objectCount);
        expect(q.object, isNotNull);
        expect(q.objectCount, greaterThanOrEqualTo(1));
        expect(q.objectCount, lessThanOrEqualTo(10));
      }
      for (int seed = 0; seed < 40; seed++) {
        final NumberQuestionGenerator generator = NumberQuestionGenerator(
          Random(seed),
        );
        for (int round = 1; round <= 2; round++) {
          final NumberQuestion q = generator.generate(
            NumberGameKind.count,
            round,
          );
          expect(q.objectCount, lessThanOrEqualTo(5), reason: 'round $round');
        }
      }
    });

    test('bigger: correct is the max of two distinct values', () {
      for (final NumberQuestion q in all.where(
        (NumberQuestion q) => q.kind == NumberGameKind.bigger,
      )) {
        expect(q.leftCount, isNot(q.rightCount));
        expect(q.correctValue, max(q.leftCount!, q.rightCount!));
        expect(q.choices.toSet(), <int>{q.leftCount!, q.rightCount!});
        if (q.groupsMode) {
          expect(q.object, isNotNull);
          expect(q.correctValue, lessThanOrEqualTo(6));
        }
      }
    });

    test('bigger: early rounds use pictured groups, later numerals', () {
      for (int seed = 0; seed < 20; seed++) {
        final NumberQuestionGenerator generator = NumberQuestionGenerator(
          Random(seed),
        );
        for (int round = 1; round <= 2; round++) {
          expect(
            generator.generate(NumberGameKind.bigger, round).groupsMode,
            isTrue,
          );
        }
        for (int round = 3; round <= 5; round++) {
          expect(
            generator.generate(NumberGameKind.bigger, round).groupsMode,
            isFalse,
          );
        }
      }
    });

    test('addSubtract: results are arithmetically correct within ١٠', () {
      for (final NumberQuestion q in all.where(
        (NumberQuestion q) => q.kind == NumberGameKind.addSubtract,
      )) {
        final int expected = q.isAddition
            ? q.firstOperand! + q.secondOperand!
            : q.firstOperand! - q.secondOperand!;
        expect(q.correctValue, expected);
        expect(q.firstOperand, greaterThanOrEqualTo(1));
        expect(q.secondOperand, greaterThanOrEqualTo(1));
        expect(q.correctValue, greaterThanOrEqualTo(1));
        expect(q.correctValue, lessThanOrEqualTo(10));
        if (!q.isAddition) {
          expect(q.secondOperand, lessThan(q.firstOperand!));
        }
        expect(q.object, isNotNull);
      }
    });

    test('addSubtract: first rounds are gentle addition only', () {
      for (int seed = 0; seed < 40; seed++) {
        final NumberQuestionGenerator generator = NumberQuestionGenerator(
          Random(seed),
        );
        for (int round = 1; round <= 2; round++) {
          final NumberQuestion q = generator.generate(
            NumberGameKind.addSubtract,
            round,
          );
          expect(q.isAddition, isTrue);
          expect(q.correctValue, lessThanOrEqualTo(5));
        }
      }
    });

    test('missing: consecutive sequence, hidden value is correct', () {
      for (final NumberQuestion q in all.where(
        (NumberQuestion q) => q.kind == NumberGameKind.missing,
      )) {
        expect(q.sequenceValues.length, inInclusiveRange(4, 5));
        for (int i = 1; i < q.sequenceValues.length; i++) {
          expect(q.sequenceValues[i], q.sequenceValues[i - 1] + 1);
        }
        expect(q.missingIndex, greaterThanOrEqualTo(1));
        expect(q.missingIndex, lessThan(q.sequenceValues.length));
        expect(q.correctValue, q.sequenceValues[q.missingIndex!]);
        expect(q.sequenceValues.first, greaterThanOrEqualTo(1));
        expect(q.sequenceValues.last, lessThanOrEqualTo(20));
      }
    });

    test('missing: sequences stay within ١–١٠ in early rounds', () {
      for (int seed = 0; seed < 40; seed++) {
        final NumberQuestionGenerator generator = NumberQuestionGenerator(
          Random(seed),
        );
        for (int round = 1; round <= 3; round++) {
          final NumberQuestion q = generator.generate(
            NumberGameKind.missing,
            round,
          );
          expect(q.sequenceValues.last, lessThanOrEqualTo(10));
        }
      }
    });

    test('spoken prompts are Arabic and non-empty', () {
      for (final NumberQuestion q in all) {
        expect(q.spokenPromptAr, isNotEmpty);
        expect(q.spokenPromptAr, matches(RegExp(r'[؀-ۿ]')));
        expect(q.bubblePromptAr, isNotEmpty);
      }
    });

    test('same seed reproduces the same questions', () {
      List<int> run() {
        final NumberQuestionGenerator generator = NumberQuestionGenerator(
          Random(7),
        );
        return <int>[
          for (final NumberGameKind kind in NumberGameKind.values)
            for (int round = 1; round <= 5; round++)
              generator.generate(kind, round).correctValue,
        ];
      }

      expect(run(), run());
    });
  });
}
