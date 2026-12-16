import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:little_words_adventure/services/audio/speech_queue.dart';

void main() {
  group('SpeechQueue', () {
    test(
      'never interrupts current speech and plays pending after it',
      () async {
        final List<String> started = <String>[];
        final Map<String, Completer<void>> completers =
            <String, Completer<void>>{};
        final SpeechQueue queue = SpeechQueue(
          player: (String text, String language) {
            started.add(text);
            return completers.putIfAbsent(text, Completer<void>.new).future;
          },
          stopper: () async {},
        );

        final Future<void> praise = queue.enqueue('Awesome!');
        final Future<void> prompt = queue.enqueue('Find the Cat!');
        await Future<void>.delayed(Duration.zero);

        expect(started, <String>['Awesome!']);
        expect(queue.currentText, 'Awesome!');
        expect(queue.pendingText, 'Find the Cat!');

        completers['Awesome!']!.complete();
        await praise;
        await Future<void>.delayed(Duration.zero);
        expect(started, <String>['Awesome!', 'Find the Cat!']);

        completers['Find the Cat!']!.complete();
        await prompt;
        expect(queue.isSpeaking, isFalse);
      },
    );

    test('latest pending phrase replaces stale queued prompts', () async {
      final List<String> started = <String>[];
      final Completer<void> current = Completer<void>();
      final SpeechQueue queue = SpeechQueue(
        player: (String text, String language) {
          started.add(text);
          return text == 'You found it!'
              ? current.future
              : Future<void>.value();
        },
        stopper: () async {},
      );

      final Future<void> praise = queue.enqueue('You found it!');
      final Future<void> stale = queue.enqueue('Find the Cat!');
      final Future<void> latest = queue.enqueue('Find the Dog!');
      await stale; // Superseded before starting; must not hang.
      expect(queue.pendingText, 'Find the Dog!');

      current.complete();
      await praise;
      await latest;
      expect(started, <String>['You found it!', 'Find the Dog!']);
    });

    test('duplicate current or pending speech is coalesced', () async {
      int starts = 0;
      final Completer<void> current = Completer<void>();
      final SpeechQueue queue = SpeechQueue(
        player: (String text, String language) {
          starts += 1;
          return current.future;
        },
        stopper: () async {},
      );

      final Future<void> first = queue.enqueue('Try again! You can do it!');
      final Future<void> duplicate = queue.enqueue('Try again! You can do it!');
      expect(identical(first, duplicate), isTrue);
      await Future<void>.delayed(Duration.zero);
      expect(starts, 1);

      current.complete();
      await first;
    });

    test('clearPending lets current praise finish', () async {
      final List<String> started = <String>[];
      final Completer<void> current = Completer<void>();
      bool stopped = false;
      final SpeechQueue queue = SpeechQueue(
        player: (String text, String language) {
          started.add(text);
          return current.future;
        },
        stopper: () async => stopped = true,
      );

      final Future<void> praise = queue.enqueue('Brilliant!');
      final Future<void> prompt = queue.enqueue('Find the Fish!');
      queue.clearPending();
      await prompt;
      expect(stopped, isFalse);
      expect(queue.currentText, 'Brilliant!');

      current.complete();
      await praise;
      expect(started, <String>['Brilliant!']);
    });

    test('explicit stop clears current and pending speech', () async {
      final Completer<void> current = Completer<void>();
      bool stopped = false;
      final SpeechQueue queue = SpeechQueue(
        player: (_, _) => current.future,
        stopper: () async => stopped = true,
      );

      final Future<void> praise = queue.enqueue('Amazing!');
      final Future<void> prompt = queue.enqueue('Find the Pig!');
      await queue.stop();
      await Future.wait(<Future<void>>[praise, prompt]);

      expect(stopped, isTrue);
      expect(queue.isSpeaking, isFalse);
      expect(queue.hasPending, isFalse);
    });

    test(
      'timeout fallback prevents a stuck platform callback deadlock',
      () async {
        final List<String> started = <String>[];
        int stops = 0;
        final SpeechQueue queue = SpeechQueue(
          player: (String text, String language) {
            started.add(text);
            return text == 'Stuck phrase'
                ? Completer<void>().future
                : Future<void>.value();
          },
          stopper: () async => stops += 1,
          timeoutFor: (_) => const Duration(milliseconds: 10),
        );

        await queue.enqueue('Stuck phrase');
        await queue.enqueue('Next phrase');

        expect(stops, 1);
        expect(started, <String>['Stuck phrase', 'Next phrase']);
      },
    );
    test('queued praise cannot be superseded by the next prompt', () async {
      final List<String> started = <String>[];
      final Map<String, Completer<void>> completers =
          <String, Completer<void>>{};
      final SpeechQueue queue = SpeechQueue(
        player: (String text, String language) {
          started.add(text);
          return completers.putIfAbsent(text, Completer<void>.new).future;
        },
        stopper: () async {},
      );

      final Future<void> encouragement = queue.enqueue(
        'Try again! You can do it!',
        protected: true,
      );
      final Future<void> praise = queue.enqueue('Awesome!', protected: true);
      final Future<void> prompt = queue.enqueue('Find the Cat!');
      await Future<void>.delayed(Duration.zero);
      expect(started, <String>['Try again! You can do it!']);
      expect(queue.pendingText, 'Awesome!');

      completers['Try again! You can do it!']!.complete();
      await encouragement;
      await Future<void>.delayed(Duration.zero);
      expect(started, <String>['Try again! You can do it!', 'Awesome!']);

      completers['Awesome!']!.complete();
      await praise;
      await Future<void>.delayed(Duration.zero);
      expect(started.last, 'Find the Cat!');
      completers['Find the Cat!']!.complete();
      await prompt;
    });
    test(
      'essential prompt survives praise and plays right after it',
      () async {
        final List<String> started = <String>[];
        final Map<String, Completer<void>> completers =
            <String, Completer<void>>{};
        final SpeechQueue queue = SpeechQueue(
          player: (String text, String language) {
            started.add(text);
            return completers.putIfAbsent(text, Completer<void>.new).future;
          },
          stopper: () async {},
        );

        // The hub welcome is speaking; the hear game's number
        // prompt queues as essential; a quick wrong tap's praise
        // must not swallow it.
        final Future<void> welcome = queue.enqueue('Welcome!');
        final Future<void> prompt = queue.enqueue(
          'Tap number five',
          essential: true,
        );
        final Future<void> praise = queue.enqueue(
          'Try again!',
          protected: true,
        );
        await Future<void>.delayed(Duration.zero);
        expect(started, <String>['Welcome!']);

        completers['Welcome!']!.complete();
        await welcome;
        await Future<void>.delayed(Duration.zero);
        expect(started, <String>['Welcome!', 'Try again!']);

        completers['Try again!']!.complete();
        await praise;
        await Future<void>.delayed(Duration.zero);
        expect(started.last, 'Tap number five');

        completers['Tap number five']!.complete();
        await prompt;
        expect(queue.isSpeaking, isFalse);
      },
    );

    test('ordinary speech cannot replace a pending essential prompt', () async {
      final List<String> started = <String>[];
      final Completer<void> current = Completer<void>();
      final SpeechQueue queue = SpeechQueue(
        player: (String text, String language) {
          started.add(text);
          return text == 'Welcome!' ? current.future : Future<void>.value();
        },
        stopper: () async {},
      );

      final Future<void> welcome = queue.enqueue('Welcome!');
      final Future<void> prompt = queue.enqueue(
        'Tap number five',
        essential: true,
      );
      final Future<void> ordinary = queue.enqueue('Some other phrase');
      expect(queue.pendingText, 'Tap number five');

      current.complete();
      await welcome;
      await prompt;
      await ordinary;
      expect(started, <String>['Welcome!', 'Tap number five']);
    });

    test('a newer essential prompt replaces the older essential one', () async {
      final List<String> started = <String>[];
      final Completer<void> current = Completer<void>();
      final SpeechQueue queue = SpeechQueue(
        player: (String text, String language) {
          started.add(text);
          return text == 'Welcome!' ? current.future : Future<void>.value();
        },
        stopper: () async {},
      );

      final Future<void> welcome = queue.enqueue('Welcome!');
      final Future<void> stale = queue.enqueue(
        'Tap number five',
        essential: true,
      );
      final Future<void> latest = queue.enqueue(
        'Tap number seven',
        essential: true,
      );
      await stale; // Superseded by the newer round's prompt.
      expect(queue.pendingText, 'Tap number seven');

      current.complete();
      await welcome;
      await latest;
      expect(started, <String>['Welcome!', 'Tap number seven']);
    });

    test('sequence plays stages in order with pauses and callbacks', () async {
      final List<String> started = <String>[];
      final List<Completer<void>> speech = <Completer<void>>[];
      final List<Duration> pauses = <Duration>[];
      final List<Completer<void>> pauseCompleters = <Completer<void>>[];
      final List<int> stages = <int>[];
      bool? finished;
      final SpeechQueue queue = SpeechQueue(
        player: (String text, String language) {
          started.add(text);
          final Completer<void> completer = Completer<void>();
          speech.add(completer);
          return completer.future;
        },
        stopper: () async {},
        delay: (Duration duration) {
          pauses.add(duration);
          final Completer<void> completer = Completer<void>();
          pauseCompleters.add(completer);
          return completer.future;
        },
      );

      final Future<bool> sequence = queue.enqueueSequence(
        <String>['Ah, ah.', 'A.', 'Apple.'],
        pause: const Duration(milliseconds: 350),
        onStage: stages.add,
        onFinished: (bool completed) => finished = completed,
      );
      await Future<void>.delayed(Duration.zero);
      expect(started, <String>['Ah, ah.']);
      expect(stages, <int>[0]);

      speech[0].complete();
      await Future<void>.delayed(Duration.zero);
      expect(pauses, <Duration>[const Duration(milliseconds: 350)]);
      expect(started, <String>['Ah, ah.']);

      pauseCompleters[0].complete();
      await Future<void>.delayed(Duration.zero);
      expect(started, <String>['Ah, ah.', 'A.']);
      expect(stages, <int>[0, 1]);

      speech[1].complete();
      await Future<void>.delayed(Duration.zero);
      pauseCompleters[1].complete();
      await Future<void>.delayed(Duration.zero);
      expect(started, <String>['Ah, ah.', 'A.', 'Apple.']);
      expect(stages, <int>[0, 1, 2]);

      speech[2].complete();
      expect(await sequence, isTrue);
      expect(finished, isTrue);
      expect(queue.isSpeaking, isFalse);
    });

    test(
      'newest sequence replaces unstarted segments without clipping',
      () async {
        final List<String> started = <String>[];
        final List<Completer<void>> speech = <Completer<void>>[];
        final SpeechQueue queue = SpeechQueue(
          player: (String text, String language) {
            started.add(text);
            final Completer<void> completer = Completer<void>();
            speech.add(completer);
            return completer.future;
          },
          stopper: () async {},
          delay: (_) async {},
        );

        final Future<bool> first = queue.enqueueSequence(<String>[
          'Ah, ah.',
          'A.',
          'Apple.',
        ]);
        final Future<bool> newest = queue.enqueueSequence(<String>[
          'Da, da.',
          'D.',
          'Dog.',
        ]);
        await Future<void>.delayed(Duration.zero);
        expect(started, <String>['Ah, ah.']);
        expect(await first, isFalse);

        speech[0].complete();
        await Future<void>.delayed(Duration.zero);
        expect(started, <String>['Ah, ah.', 'Da, da.']);

        speech[1].complete();
        await Future<void>.delayed(Duration.zero);
        speech[2].complete();
        await Future<void>.delayed(Duration.zero);
        speech[3].complete();
        expect(await newest, isTrue);
        expect(started, <String>['Ah, ah.', 'Da, da.', 'D.', 'Dog.']);
      },
    );

    test('replaying same sequence restarts after current segment', () async {
      final List<String> started = <String>[];
      final List<Completer<void>> speech = <Completer<void>>[];
      final SpeechQueue queue = SpeechQueue(
        player: (String text, String language) {
          started.add(text);
          final Completer<void> completer = Completer<void>();
          speech.add(completer);
          return completer.future;
        },
        stopper: () async {},
        delay: (_) async {},
      );
      const List<String> segments = <String>['Ah, ah.', 'A.', 'Apple.'];

      final Future<bool> first = queue.enqueueSequence(segments);
      final Future<bool> replay = queue.enqueueSequence(segments);
      speech[0].complete();
      await Future<void>.delayed(Duration.zero);
      expect(await first, isFalse);
      expect(started, <String>['Ah, ah.', 'Ah, ah.']);

      speech[1].complete();
      await Future<void>.delayed(Duration.zero);
      speech[2].complete();
      await Future<void>.delayed(Duration.zero);
      speech[3].complete();
      expect(await replay, isTrue);
      expect(started, <String>['Ah, ah.', 'Ah, ah.', 'A.', 'Apple.']);
    });

    test('praise and sequences never clip each other', () async {
      final List<String> started = <String>[];
      final List<Completer<void>> speech = <Completer<void>>[];
      final SpeechQueue queue = SpeechQueue(
        player: (String text, String language) {
          started.add(text);
          final Completer<void> completer = Completer<void>();
          speech.add(completer);
          return completer.future;
        },
        stopper: () async {},
        delay: (_) async {},
      );

      final Future<void> praise = queue.enqueue('Awesome!', protected: true);
      final Future<bool> sequence = queue.enqueueSequence(<String>[
        'Ah, ah.',
        'A.',
        'Apple.',
      ]);
      await Future<void>.delayed(Duration.zero);
      expect(started, <String>['Awesome!']);

      speech[0].complete();
      await praise;
      await Future<void>.delayed(Duration.zero);
      expect(started, <String>['Awesome!', 'Ah, ah.']);

      final Future<void> laterPraise = queue.enqueue(
        'Brilliant!',
        protected: true,
      );
      speech[1].complete();
      await Future<void>.delayed(Duration.zero);
      speech[2].complete();
      await Future<void>.delayed(Duration.zero);
      expect(started, <String>['Awesome!', 'Ah, ah.', 'A.', 'Apple.']);
      speech[3].complete();
      expect(await sequence, isTrue);
      await Future<void>.delayed(Duration.zero);
      expect(started.last, 'Brilliant!');
      speech[4].complete();
      await laterPraise;
    });

    test('clearPending during pause cancels remaining sequence', () async {
      final List<String> started = <String>[];
      final Completer<void> first = Completer<void>();
      final Completer<void> pause = Completer<void>();
      bool? finished;
      final SpeechQueue queue = SpeechQueue(
        player: (String text, String language) {
          started.add(text);
          return first.future;
        },
        stopper: () async {},
        delay: (_) => pause.future,
      );

      final Future<bool> sequence = queue.enqueueSequence(<String>[
        'Ah, ah.',
        'A.',
        'Apple.',
      ], onFinished: (bool completed) => finished = completed);
      first.complete();
      await Future<void>.delayed(Duration.zero);
      queue.clearPending();
      expect(await sequence, isFalse);
      expect(finished, isFalse);
      pause.complete();
      await Future<void>.delayed(Duration.zero);
      expect(started, <String>['Ah, ah.']);
      expect(queue.isSpeaking, isFalse);
    });

    test('explicit stop clears sequence and calls finished false', () async {
      final Completer<void> current = Completer<void>();
      bool stopped = false;
      bool? finished;
      final SpeechQueue queue = SpeechQueue(
        player: (_, _) => current.future,
        stopper: () async => stopped = true,
        delay: (_) async {},
      );

      final Future<bool> sequence = queue.enqueueSequence(<String>[
        'Ah, ah.',
        'A.',
        'Apple.',
      ], onFinished: (bool completed) => finished = completed);
      await queue.stop();
      expect(await sequence, isFalse);
      expect(finished, isFalse);
      expect(stopped, isTrue);
      expect(queue.isSpeaking, isFalse);
      expect(queue.hasPending, isFalse);
    });

    test('language is passed to the player per phrase', () async {
      final List<(String, String)> spoken = <(String, String)>[];
      final SpeechQueue queue = SpeechQueue(
        player: (String text, String language) async {
          spoken.add((text, language));
        },
        stopper: () async {},
      );

      await queue.enqueue('Find the Cat!');
      await queue.enqueue('دوس على رقم خمسة', language: 'ar-EG');
      await queue.enqueueSequence(<String>['واحد', 'اتنين'], language: 'ar-EG');

      expect(spoken, <(String, String)>[
        ('Find the Cat!', 'en-US'),
        ('دوس على رقم خمسة', 'ar-EG'),
        ('واحد', 'ar-EG'),
        ('اتنين', 'ar-EG'),
      ]);
    });

    test('same text in another language is not coalesced', () async {
      final List<(String, String)> spoken = <(String, String)>[];
      final Completer<void> current = Completer<void>();
      final SpeechQueue queue = SpeechQueue(
        player: (String text, String language) {
          spoken.add((text, language));
          return spoken.length == 1 ? current.future : Future<void>.value();
        },
        stopper: () async {},
      );

      final Future<void> english = queue.enqueue('Five!');
      final Future<void> arabic = queue.enqueue('Five!', language: 'ar-EG');
      expect(identical(english, arabic), isFalse);

      current.complete();
      await english;
      await arabic;
      expect(spoken, <(String, String)>[
        ('Five!', 'en-US'),
        ('Five!', 'ar-EG'),
      ]);
    });
  });
}
