import 'dart:math';

/// Arabic numbers content + question generation for جزيرة الأرقام
/// (Numbers Island).
///
/// The island is fully Arabic: Eastern Arabic numerals
/// (٠١٢٣٤٥٦٧٨٩) on screen and Egyptian-friendly spoken number names
/// through the app's AudioService. The core range is ١–١٠ for the
/// app's 3–6 age band; ١١–٢٠ only appears in later rounds, and
/// addition/subtraction stays within ١٠.
///
/// Everything here is pure Dart with an injectable [Random], so the
/// correctness of every generated question (counts, sums,
/// differences, bigger/smaller, missing-number logic) is verified
/// programmatically in `test/numbers_logic_test.dart`.

/// Eastern Arabic digits, index = Western digit value.
const List<String> _arabicDigits = <String>[
  '٠',
  '١',
  '٢',
  '٣',
  '٤',
  '٥',
  '٦',
  '٧',
  '٨',
  '٩',
];

/// Render [value] with Eastern Arabic numerals (e.g. 13 → ١٣).
String arabicNumeral(int value) {
  if (value == 0) return _arabicDigits[0];
  final bool negative = value < 0;
  int remaining = value.abs();
  final List<String> digits = <String>[];
  while (remaining > 0) {
    digits.add(_arabicDigits[remaining % 10]);
    remaining ~/= 10;
  }
  final String body = digits.reversed.join();
  return negative ? '-$body' : body;
}

/// Spoken Arabic names for ٠–٢٠, Egyptian-friendly forms
/// (اتنين، تلاتة، حداشر…) so the voice matches how the child hears
/// numbers at home and in Arabic maths lessons.
const List<String> numberNamesAr = <String>[
  'صفر',
  'واحد',
  'اتنين',
  'تلاتة',
  'أربعة',
  'خمسة',
  'ستة',
  'سبعة',
  'تمانية',
  'تسعة',
  'عشرة',
  'حداشر',
  'اتناشر',
  'تلتاشر',
  'أربعتاشر',
  'خمستاشر',
  'ستاشر',
  'سبعتاشر',
  'تمنتاشر',
  'تسعتاشر',
  'عشرين',
];

/// Spoken name for [value] (٠–٢٠). Out-of-range values fall back to
/// the numeral string so speech never crashes on unexpected input.
String numberNameAr(int value) {
  if (value >= 0 && value < numberNamesAr.length) {
    return numberNamesAr[value];
  }
  return arabicNumeral(value);
}

/// Short, warm Arabic praise phrases (spoken by Finn after success).
const List<String> numbersPraiseAr = <String>[
  'برافو عليك!',
  'أحسنت!',
  'رائع!',
  'انت شاطر أوي!',
  'برافو، صح!',
  'ممتاز!',
];

/// Gentle Arabic encouragement after a miss — never a buzzer.
const List<String> numbersTryAgainAr = <String>[
  'حاول مرة تانية، انت تقدر!',
  'قربت! جرّب تاني!',
  'معلش، فكّر شوية وحاول تاني!',
];

/// Countable picture sets: emoji + Arabic name for the spoken prompt
/// ("عدّ التفاح…"). Emoji keeps the island consistent with the app's
/// picture-card style and needs no new binary assets.
class CountableObject {
  const CountableObject(this.emoji, this.nameAr);

  final String emoji;
  final String nameAr;
}

const List<CountableObject> countableObjects = <CountableObject>[
  CountableObject('🍎', 'التفاح'),
  CountableObject('🍓', 'الفراولة'),
  CountableObject('🍊', 'البرتقال'),
  CountableObject('⭐', 'النجوم'),
  CountableObject('🎈', 'البلالين'),
  CountableObject('🐥', 'الكتاكيت'),
  CountableObject('🦋', 'الفراشات'),
  CountableObject('⚽', 'الكور'),
];

/// The five Numbers Island mini-games.
enum NumberGameKind {
  /// اسمع الرقم واختاره — hear a number name, tap its numeral.
  hear,

  /// عدّ واختار — count pictured objects, tap the numeral.
  count,

  /// مين أكبر — choose the bigger group / number.
  bigger,

  /// جمع وطرح بالصور — visual addition/subtraction with objects.
  addSubtract,

  /// الرقم الناقص — tap the missing number in a sequence.
  missing,
}

/// Display + spoken metadata for one mini-game (hub card).
class NumberGameInfo {
  const NumberGameInfo({
    required this.kind,
    required this.titleAr,
    required this.subtitleAr,
    required this.emoji,
  });

  final NumberGameKind kind;
  final String titleAr;
  final String subtitleAr;
  final String emoji;
}

const List<NumberGameInfo> numberGames = <NumberGameInfo>[
  NumberGameInfo(
    kind: NumberGameKind.hear,
    titleAr: 'اسمع الرقم واختاره',
    subtitleAr: 'اسمع ودوس على الرقم',
    emoji: '👂',
  ),
  NumberGameInfo(
    kind: NumberGameKind.count,
    titleAr: 'عدّ واختار',
    subtitleAr: 'عدّ الحاجات واختار الرقم',
    emoji: '🍎',
  ),
  NumberGameInfo(
    kind: NumberGameKind.bigger,
    titleAr: 'مين أكبر',
    subtitleAr: 'دوس على الأكبر',
    emoji: '🐘',
  ),
  NumberGameInfo(
    kind: NumberGameKind.addSubtract,
    titleAr: 'جمع وطرح بالصور',
    subtitleAr: 'زائد وناقص بالصور',
    emoji: '➕',
  ),
  NumberGameInfo(
    kind: NumberGameKind.missing,
    titleAr: 'الرقم الناقص',
    subtitleAr: 'ايه الرقم اللي ناقص؟',
    emoji: '🧩',
  ),
];

/// One generated question. Only the fields relevant to [kind] are
/// meaningful; [choices] always contains [correctValue] exactly
/// once (for [NumberGameKind.bigger] the choices are the two
/// compared values).
class NumberQuestion {
  const NumberQuestion({
    required this.kind,
    required this.choices,
    required this.correctValue,
    this.targetNumber,
    this.object,
    this.objectCount,
    this.leftCount,
    this.rightCount,
    this.groupsMode = false,
    this.firstOperand,
    this.secondOperand,
    this.isAddition = true,
    this.sequenceValues = const <int>[],
    this.missingIndex,
  });

  final NumberGameKind kind;

  /// Numeral choices shown to the child (shuffled, unique).
  final List<int> choices;

  /// The one correct value; `choices` contains it exactly once.
  final int correctValue;

  /// hear: the number Finn says out loud.
  final int? targetNumber;

  /// count / bigger-groups / addSubtract: the pictured objects.
  final CountableObject? object;

  /// count: how many objects are pictured.
  final int? objectCount;

  /// bigger: the two compared values (left/right as displayed).
  final int? leftCount;
  final int? rightCount;

  /// bigger: true while comparing pictured groups (early rounds),
  /// false when comparing bare numerals.
  final bool groupsMode;

  /// addSubtract: `firstOperand ± secondOperand = correctValue`.
  final int? firstOperand;
  final int? secondOperand;
  final bool isAddition;

  /// missing: the full consecutive sequence, with [missingIndex]
  /// hidden behind ؟ on screen.
  final List<int> sequenceValues;
  final int? missingIndex;

  /// The spoken Arabic prompt Finn says for this question.
  String get spokenPromptAr {
    switch (kind) {
      case NumberGameKind.hear:
        return 'دوس على رقم ${numberNameAr(targetNumber!)}';
      case NumberGameKind.count:
        return 'عدّ ${object!.nameAr} ودوس على الرقم الصح';
      case NumberGameKind.bigger:
        return groupsMode ? 'دوس على المجموعة الأكبر' : 'دوس على الرقم الأكبر';
      case NumberGameKind.addSubtract:
        final String op = isAddition ? 'زائد' : 'ناقص';
        return '${numberNameAr(firstOperand!)} $op '
            '${numberNameAr(secondOperand!)} يساوي كام؟';
      case NumberGameKind.missing:
        return 'ايه الرقم الناقص؟';
    }
  }

  /// Short Arabic line shown in Finn's speech bubble.
  String get bubblePromptAr {
    switch (kind) {
      case NumberGameKind.hear:
        return 'اسمع الرقم ودوس عليه! 🔊';
      case NumberGameKind.count:
        return 'عدّ ${object!.nameAr} ${object!.emoji}';
      case NumberGameKind.bigger:
        return groupsMode ? 'مين المجموعة الأكبر؟' : 'مين الرقم الأكبر؟';
      case NumberGameKind.addSubtract:
        final String op = isAddition ? '+' : '−';
        return '${arabicNumeral(firstOperand!)} $op '
            '${arabicNumeral(secondOperand!)} = ؟';
      case NumberGameKind.missing:
        return 'ايه الرقم الناقص؟';
    }
  }
}

/// Generates [NumberQuestion]s with a gentle difficulty ramp over
/// rounds ١–٥: small numbers first, ١١–٢٠ only in later rounds.
class NumberQuestionGenerator {
  NumberQuestionGenerator([Random? random]) : _random = random ?? Random();

  final Random _random;

  /// Highest number used in [round] (1-based) for hear/bigger.
  static int maxNumberForRound(int round) => round >= 4 ? 20 : 10;

  /// Highest countable group size in [round].
  static int maxCountForRound(int round) => round <= 2 ? 5 : 10;

  /// Numeral choices per question in [round] (bigger always has 2).
  static int choiceCountForRound(int round) => round <= 2 ? 3 : 4;

  NumberQuestion generate(NumberGameKind kind, int round) {
    switch (kind) {
      case NumberGameKind.hear:
        return _hear(round);
      case NumberGameKind.count:
        return _count(round);
      case NumberGameKind.bigger:
        return _bigger(round);
      case NumberGameKind.addSubtract:
        return _addSubtract(round);
      case NumberGameKind.missing:
        return _missing(round);
    }
  }

  NumberQuestion _hear(int round) {
    final int max = maxNumberForRound(round);
    // Later rounds lean into ١١–٢٠ so the new range actually appears,
    // while still mixing in familiar numbers.
    final int target = (round >= 4 && _random.nextBool())
        ? 11 + _random.nextInt(10)
        : 1 + _random.nextInt(10);
    return NumberQuestion(
      kind: NumberGameKind.hear,
      targetNumber: target,
      correctValue: target,
      choices: _choices(
        correct: target,
        count: choiceCountForRound(round),
        min: 1,
        max: max,
      ),
    );
  }

  NumberQuestion _count(int round) {
    final int count = 1 + _random.nextInt(maxCountForRound(round));
    final CountableObject object =
        countableObjects[_random.nextInt(countableObjects.length)];
    return NumberQuestion(
      kind: NumberGameKind.count,
      object: object,
      objectCount: count,
      correctValue: count,
      choices: _choices(
        correct: count,
        count: choiceCountForRound(round),
        min: 1,
        max: 10,
      ),
    );
  }

  NumberQuestion _bigger(int round) {
    final bool groups = round <= 2;
    final int maxValue = groups ? 6 : maxNumberForRound(round);
    int left = 1 + _random.nextInt(maxValue);
    int right = 1 + _random.nextInt(maxValue);
    while (right == left) {
      right = 1 + _random.nextInt(maxValue);
    }
    final int correct = max(left, right);
    final List<int> choices = <int>[left, right]..shuffle(_random);
    return NumberQuestion(
      kind: NumberGameKind.bigger,
      object: groups
          ? countableObjects[_random.nextInt(countableObjects.length)]
          : null,
      leftCount: left,
      rightCount: right,
      groupsMode: groups,
      correctValue: correct,
      choices: choices,
    );
  }

  NumberQuestion _addSubtract(int round) {
    final bool addition = round <= 2 ? true : _random.nextBool();
    final int first;
    final int second;
    final int result;
    if (addition) {
      final int cap = round <= 2 ? 5 : 10;
      first = 1 + _random.nextInt(cap - 1);
      second = 1 + _random.nextInt(cap - first);
      result = first + second;
    } else {
      first = 2 + _random.nextInt(9); // ٢–١٠
      second = 1 + _random.nextInt(first - 1); // keeps result ≥ ١
      result = first - second;
    }
    return NumberQuestion(
      kind: NumberGameKind.addSubtract,
      object: countableObjects[_random.nextInt(countableObjects.length)],
      firstOperand: first,
      secondOperand: second,
      isAddition: addition,
      correctValue: result,
      choices: _choices(
        correct: result,
        count: choiceCountForRound(round),
        min: 1,
        max: 10,
      ),
    );
  }

  NumberQuestion _missing(int round) {
    final int length = round <= 2 ? 4 : 5;
    final int maxStart = (round >= 4 ? 20 : 10) - length + 1;
    final int start = 1 + _random.nextInt(maxStart);
    final List<int> sequence = List<int>.generate(length, (int i) => start + i);
    // Never hide the first number: it is the child's anchor.
    final int missingIndex = 1 + _random.nextInt(length - 1);
    final int correct = sequence[missingIndex];
    return NumberQuestion(
      kind: NumberGameKind.missing,
      sequenceValues: sequence,
      missingIndex: missingIndex,
      correctValue: correct,
      choices: _choices(
        correct: correct,
        count: choiceCountForRound(round),
        min: 1,
        max: 20,
      ),
    );
  }

  /// Unique shuffled choices containing [correct] exactly once,
  /// preferring near neighbours (±١، ±٢…) so the child practises
  /// telling close numbers apart.
  List<int> _choices({
    required int correct,
    required int count,
    required int min,
    required int max,
  }) {
    final Set<int> picked = <int>{correct};
    final List<int> offsets = <int>[1, -1, 2, -2, 3, -3, 4, -4, 5, -5]
      ..shuffle(_random);
    for (final int offset in offsets) {
      if (picked.length >= count) break;
      final int candidate = correct + offset;
      if (candidate >= min && candidate <= max) picked.add(candidate);
    }
    // Fallback sweep in case the near neighbours ran out (tiny ranges).
    for (int value = min; picked.length < count && value <= max; value++) {
      picked.add(value);
    }
    return picked.toList()..shuffle(_random);
  }
}
