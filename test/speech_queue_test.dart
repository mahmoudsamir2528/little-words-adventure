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
          player: (String text) {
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
        player: (String text) {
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
        player: (String text) {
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
        player: (String text) {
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
        player: (_) => current.future,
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
          player: (String text) {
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
        player: (String text) {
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
  });
}
