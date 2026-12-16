import 'dart:async';

/// Plays one complete utterance in [language] (a BCP-47 tag such as
/// `en-US` or `ar-EG`) and completes when it has finished.
typedef SpeechPlayer = Future<void> Function(String text, String language);

/// Language assumed when a caller does not specify one.
const String defaultSpeechLanguage = 'en-US';

/// Stops the platform speech engine. Used only for an explicit mute/stop
/// or after the generous completion-timeout fallback has expired.
typedef SpeechStopper = Future<void> Function();

/// Estimates the longest a phrase should reasonably take to speak.
///
/// This is deliberately generous: it is only a deadlock guard for a
/// platform completion callback that never arrives, not the normal way
/// a phrase ends.
typedef SpeechTimeoutFor = Duration Function(String text);

/// Waits between sequence segments. Injectable for deterministic tests.
typedef SpeechDelay = Future<void> Function(Duration duration);

/// Called immediately before a sequence segment starts speaking.
typedef SpeechStageCallback = void Function(int stageIndex);

/// Called exactly once when a sequence completes or is superseded,
/// cleared, muted, or otherwise cancelled before all segments play.
typedef SpeechSequenceFinished = void Function(bool completed);

class _SpeechSequence {
  _SpeechSequence({
    required this.segments,
    required this.pause,
    this.language = defaultSpeechLanguage,
    this.onStage,
    this.onFinished,
  });

  final List<String> segments;
  final Duration pause;
  final String language;
  final SpeechStageCallback? onStage;
  final SpeechSequenceFinished? onFinished;
  final Completer<bool> completer = Completer<bool>();

  bool cancelled = false;
  bool _finished = false;

  void finish(bool completed) {
    if (_finished) return;
    _finished = true;
    if (!completer.isCompleted) completer.complete(completed);
    try {
      onFinished?.call(completed);
    } catch (_) {
      // A UI callback must never break the speech queue.
    }
  }
}

class _SpeechRequest {
  _SpeechRequest(
    this.text, {
    this.language = defaultSpeechLanguage,
    this.sequence,
    this.stageIndex,
    this.essential = false,
  });

  final String text;
  final String language;
  final _SpeechSequence? sequence;
  final int? stageIndex;

  /// A prompt the child must hear to keep playing (e.g. the hear
  /// game's number). An essential pending prompt is never dropped
  /// by later praise or ordinary speech; it plays right after any
  /// praise ahead of it. Only a newer essential prompt, an explicit
  /// clear, or a stop replaces it.
  final bool essential;
  final Completer<void> completer = Completer<void>();

  void complete() {
    if (!completer.isCompleted) completer.complete();
  }
}

/// A tiny, testable speech queue with a child-friendly policy:
///
/// * A phrase or sequence segment that has started is **never
///   interrupted** by another phrase, a sound effect, a rebuild, or a
///   state update.
/// * At most one ordinary phrase and one protected praise/encouragement
///   phrase wait behind it. A newer ordinary request replaces the older
///   ordinary phrase, so rapid taps cannot build a long backlog of stale
///   prompts; a following prompt can never supersede queued praise.
/// * A multi-segment sequence plays in order with a pause between
///   segments and a stage callback as each segment starts. A newer
///   sequence (or an ordinary prompt) cancels only segments that have
///   not started; the segment already speaking finishes first.
/// * Queued praise plays before a queued sequence. Praise requested
///   while a sequence is active waits until that sequence finishes, so
///   neither the praise nor the learning sequence is clipped.
/// * An essential pending prompt (one the child must hear to play)
///   is never dropped by later praise or ordinary speech; it plays
///   immediately after any praise ahead of it.
/// * Repeating the phrase that is already speaking (or already waiting)
///   is coalesced instead of being spoken twice.
/// * [stop] is reserved for an explicit mute/dispose. [clearPending]
///   drops queued speech and unstarted sequence segments while letting
///   the current segment/phrase finish.
/// * If the platform completion future/callback never arrives, a
///   generous text-length timeout stops the stale utterance and moves
///   on, so the queue cannot deadlock.
class SpeechQueue {
  SpeechQueue({
    required this._player,
    required this._stopper,
    SpeechTimeoutFor? timeoutFor,
    SpeechDelay? delay,
  }) : _timeoutFor = timeoutFor ?? _defaultTimeoutFor,
       _delay = delay ?? Future<void>.delayed;

  final SpeechPlayer _player;
  final SpeechStopper _stopper;
  final SpeechTimeoutFor _timeoutFor;
  final SpeechDelay _delay;

  _SpeechRequest? _current;
  _SpeechRequest? _pendingProtected;
  _SpeechRequest? _pendingNormal;
  _SpeechSequence? _activeSequence;
  _SpeechSequence? _pendingSequence;
  Completer<void>? _pauseCompleter;
  int _generation = 0;
  int _pauseToken = 0;

  bool get isSpeaking => _current != null || _pauseCompleter != null;
  bool get hasPending =>
      _pendingProtected != null ||
      _pendingNormal != null ||
      _pendingSequence != null ||
      (_activeSequence != null && _current?.sequence == _activeSequence);
  String? get currentText => _current?.text;
  String? get pendingText =>
      _pendingProtected?.text ??
      _pendingSequence?.segments.firstOrNull ??
      _pendingNormal?.text;

  static Duration _defaultTimeoutFor(String text) {
    final int milliseconds = 1800 + (text.trim().length * 130);
    return Duration(milliseconds: milliseconds.clamp(2500, 12000));
  }

  /// Queue [text] without interrupting speech already in progress.
  ///
  /// Set [protected] for praise/encouragement. Protected speech that
  /// has not started yet cannot be superseded by a following prompt;
  /// the prompt waits behind it. Ordinary speech uses a single
  /// latest-wins slot and supersedes unstarted sequence segments, which
  /// is what mode changes/navigation prompts need.
  ///
  /// Set [essential] for a prompt the child must hear to keep
  /// playing. An essential pending prompt survives later praise
  /// (it plays immediately after that praise) and later ordinary
  /// speech; only a newer essential prompt replaces it. This keeps
  /// a quick wrong tap's encouragement from silently swallowing
  /// the hear game's number prompt. The returned future completes
  /// when this phrase finishes, when it is superseded before it
  /// starts, or when the queue is stopped.
  Future<void> enqueue(
    String text, {
    bool protected = false,
    bool essential = false,
    String language = defaultSpeechLanguage,
  }) {
    final String phrase = text.trim();
    if (phrase.isEmpty) return Future<void>.value();

    bool sameAs(_SpeechRequest? other) =>
        other != null && other.text == phrase && other.language == language;
    if (sameAs(_current)) return _current!.completer.future;
    if (sameAs(_pendingProtected)) {
      return _pendingProtected!.completer.future;
    }
    if (sameAs(_pendingNormal)) {
      return _pendingNormal!.completer.future;
    }

    final _SpeechRequest request = _SpeechRequest(
      phrase,
      language: language,
      essential: essential,
    );
    if (protected) {
      // A prompt queued before this praise is stale by the time the
      // praise has been earned, so it does not need to play after
      // it — unless it is essential: the child still needs to hear
      // it to play, so it stays queued and plays right after the
      // praise (protected speech schedules first).
      if (_pendingNormal?.essential != true) {
        _pendingNormal?.complete();
        _pendingNormal = null;
      }
      _pendingProtected?.complete();
      _pendingProtected = request;
      _scheduleNext();
    } else {
      // An essential pending prompt is only replaced by a newer
      // essential prompt; ordinary speech must not swallow it.
      if (_pendingNormal?.essential == true && !essential) {
        return _pendingNormal!.completer.future;
      }
      // Latest ordinary speech supersedes a queued sequence and the
      // unstarted remainder of an active sequence. The segment that
      // is already speaking is never clipped.
      _cancelPendingSequence();
      _cancelActiveSequenceRemainder();
      _pendingNormal?.complete();
      _pendingNormal = request;
      _scheduleNext();
    }
    return request.completer.future;
  }

  /// Queue a clean multi-segment sequence, such as
  /// sound -> letter -> example word.
  ///
  /// Segments start strictly in order. [pause] is inserted between
  /// segments, and [onStage] fires immediately before each segment so
  /// the UI highlight can stay in sync. If another sequence is active,
  /// its current segment finishes, its remaining segments are dropped,
  /// and this newest sequence plays next (after any praise that was
  /// already queued). Replaying the same sequence therefore restarts
  /// after the current segment instead of creating a duplicate backlog.
  ///
  /// The returned future completes `true` only if every segment played;
  /// it completes `false` if the sequence was superseded/cleared/stopped.
  Future<bool> enqueueSequence(
    List<String> segments, {
    Duration pause = const Duration(milliseconds: 350),
    String language = defaultSpeechLanguage,
    SpeechStageCallback? onStage,
    SpeechSequenceFinished? onFinished,
  }) {
    final List<String> cleaned = segments
        .map((segment) => segment.trim())
        .where((segment) => segment.isNotEmpty)
        .toList(growable: false);
    if (cleaned.isEmpty) {
      try {
        onFinished?.call(false);
      } catch (_) {}
      return Future<bool>.value(false);
    }

    final _SpeechSequence sequence = _SpeechSequence(
      segments: cleaned,
      pause: pause,
      language: language,
      onStage: onStage,
      onFinished: onFinished,
    );

    // The newest explicit learning sequence supersedes stale ordinary
    // prompts and any older queued sequence.
    _pendingNormal?.complete();
    _pendingNormal = null;
    _cancelPendingSequence();
    _cancelActiveSequenceRemainder();
    _pendingSequence = sequence;
    _scheduleNext();
    return sequence.completer.future;
  }

  /// Drop queued-but-not-started speech and unstarted sequence
  /// segments. Current speech keeps playing.
  void clearPending() {
    _pendingProtected?.complete();
    _pendingProtected = null;
    _pendingNormal?.complete();
    _pendingNormal = null;
    _cancelPendingSequence();
    _cancelActiveSequenceRemainder();
    _scheduleNext();
  }

  /// Explicitly stop current and queued speech (mute/dispose only).
  Future<void> stop() async {
    _generation += 1;
    _pendingProtected?.complete();
    _pendingProtected = null;
    _pendingNormal?.complete();
    _pendingNormal = null;
    _cancelPendingSequence();
    final _SpeechSequence? active = _activeSequence;
    _activeSequence = null;
    if (active != null) {
      active.cancelled = true;
      active.finish(false);
    }
    _cancelPause();
    final _SpeechRequest? current = _current;
    _current = null;
    current?.complete();
    try {
      await _stopper().timeout(const Duration(seconds: 1));
    } catch (_) {
      // A stuck platform stop must not block muting or disposal.
    }
  }

  void _cancelPendingSequence() {
    final _SpeechSequence? pending = _pendingSequence;
    _pendingSequence = null;
    if (pending != null) {
      pending.cancelled = true;
      pending.finish(false);
    }
  }

  void _cancelActiveSequenceRemainder() {
    final _SpeechSequence? active = _activeSequence;
    if (active == null || active.cancelled) return;
    active.cancelled = true;
    active.finish(false);
    if (_pauseCompleter != null) {
      // The current segment has already finished, so cancelling the
      // pause lets the newest request start promptly.
      _activeSequence = null;
      _cancelPause();
    }
    // If a segment is speaking, _run clears _activeSequence when that
    // segment finishes and then schedules the newest request.
  }

  void _cancelPause() {
    _pauseToken += 1;
    final Completer<void>? completer = _pauseCompleter;
    _pauseCompleter = null;
    if (completer != null && !completer.isCompleted) completer.complete();
  }

  void _scheduleNext() {
    if (_current != null || _pauseCompleter != null) return;

    final _SpeechRequest? protected = _pendingProtected;
    if (protected != null) {
      _pendingProtected = null;
      _start(protected);
      return;
    }

    final _SpeechSequence? sequence = _pendingSequence;
    if (sequence != null) {
      _pendingSequence = null;
      _activeSequence = sequence;
      _start(
        _SpeechRequest(
          sequence.segments.first,
          language: sequence.language,
          sequence: sequence,
          stageIndex: 0,
        ),
      );
      return;
    }

    final _SpeechRequest? normal = _pendingNormal;
    if (normal != null) {
      _pendingNormal = null;
      _start(normal);
    }
  }

  void _start(_SpeechRequest request) {
    _current = request;
    final _SpeechSequence? sequence = request.sequence;
    if (sequence != null && request.stageIndex != null) {
      try {
        sequence.onStage?.call(request.stageIndex!);
      } catch (_) {
        // Highlight callbacks must never break speech.
      }
    }
    final int generation = _generation;
    unawaited(_run(request, generation));
  }

  Future<void> _run(_SpeechRequest request, int generation) async {
    try {
      await _player(request.text, request.language).timeout(
        _timeoutFor(request.text),
        onTimeout: () async {
          // Only reached if completion signalling failed for much
          // longer than the phrase should take. Clearing the stale
          // platform utterance prevents the next phrase being ignored
          // by engines that refuse to speak while marked busy.
          try {
            await _stopper().timeout(const Duration(seconds: 1));
          } catch (_) {}
        },
      );
    } catch (_) {
      // Speech is supportive, never a reason to break gameplay.
    }

    request.complete();
    if (generation != _generation || !identical(_current, request)) {
      return;
    }
    _current = null;

    final _SpeechSequence? sequence = request.sequence;
    if (sequence == null) {
      _scheduleNext();
      return;
    }

    if (sequence.cancelled || !identical(_activeSequence, sequence)) {
      if (identical(_activeSequence, sequence)) {
        _activeSequence = null;
      }
      _scheduleNext();
      return;
    }

    final int nextStage = (request.stageIndex ?? 0) + 1;
    if (nextStage >= sequence.segments.length) {
      _activeSequence = null;
      sequence.finish(true);
      _scheduleNext();
      return;
    }

    unawaited(_pauseThenStartNext(sequence, nextStage, generation));
  }

  Future<void> _pauseThenStartNext(
    _SpeechSequence sequence,
    int nextStage,
    int generation,
  ) async {
    final int token = ++_pauseToken;
    final Completer<void> completer = Completer<void>();
    _pauseCompleter = completer;

    unawaited(
      _delay(sequence.pause).then<void>(
        (_) {
          if (token == _pauseToken && !completer.isCompleted) {
            completer.complete();
          }
        },
        onError: (_) {
          if (token == _pauseToken && !completer.isCompleted) {
            completer.complete();
          }
        },
      ),
    );

    await completer.future;
    if (token != _pauseToken) return;
    _pauseCompleter = null;

    if (generation != _generation ||
        sequence.cancelled ||
        !identical(_activeSequence, sequence)) {
      if (identical(_activeSequence, sequence)) {
        _activeSequence = null;
      }
      _scheduleNext();
      return;
    }

    _start(
      _SpeechRequest(
        sequence.segments[nextStage],
        language: sequence.language,
        sequence: sequence,
        stageIndex: nextStage,
      ),
    );
  }
}
