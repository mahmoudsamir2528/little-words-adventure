import 'dart:async';

/// Plays one complete utterance and completes when it has finished.
typedef SpeechPlayer = Future<void> Function(String text);

/// Stops the platform speech engine. Used only for an explicit mute/stop
/// or after the generous completion-timeout fallback has expired.
typedef SpeechStopper = Future<void> Function();

/// Estimates the longest a phrase should reasonably take to speak.
///
/// This is deliberately generous: it is only a deadlock guard for a
/// platform completion callback that never arrives, not the normal way
/// a phrase ends.
typedef SpeechTimeoutFor = Duration Function(String text);

class _SpeechRequest {
  _SpeechRequest(this.text);

  final String text;
  final Completer<void> completer = Completer<void>();

  void complete() {
    if (!completer.isCompleted) completer.complete();
  }
}

/// A tiny, testable speech queue with a child-friendly policy:
///
/// * A phrase that has started is **never interrupted** by another
///   phrase, a sound effect, a rebuild, or a state update.
/// * At most one ordinary phrase and one protected praise/encouragement
///   phrase wait behind it. A newer ordinary request replaces the older
///   ordinary phrase, so rapid taps cannot build a long backlog of stale
///   prompts; a following prompt can never supersede queued praise.
/// * Repeating the phrase that is already speaking (or already waiting)
///   is coalesced instead of being spoken twice.
/// * [stop] is reserved for an explicit mute/dispose. [clearPending]
///   drops only stale queued speech and lets the current praise finish.
/// * If the platform completion future/callback never arrives, a
///   generous text-length timeout stops the stale utterance and moves
///   on, so the queue cannot deadlock.
class SpeechQueue {
  SpeechQueue({
    required this._player,
    required this._stopper,
    SpeechTimeoutFor? timeoutFor,
  }) : _timeoutFor = timeoutFor ?? _defaultTimeoutFor;

  final SpeechPlayer _player;
  final SpeechStopper _stopper;
  final SpeechTimeoutFor _timeoutFor;

  _SpeechRequest? _current;
  _SpeechRequest? _pendingProtected;
  _SpeechRequest? _pendingNormal;
  int _generation = 0;

  bool get isSpeaking => _current != null;
  bool get hasPending => _pendingProtected != null || _pendingNormal != null;
  String? get currentText => _current?.text;
  String? get pendingText => _pendingProtected?.text ?? _pendingNormal?.text;

  static Duration _defaultTimeoutFor(String text) {
    final int milliseconds = 1800 + (text.trim().length * 130);
    return Duration(milliseconds: milliseconds.clamp(2500, 12000));
  }

  /// Queue [text] without interrupting speech already in progress.
  ///
  /// Set [protected] for praise/encouragement. Protected speech that
  /// has not started yet cannot be superseded by a following prompt;
  /// the prompt waits behind it. Ordinary speech uses a single
  /// latest-wins slot. The returned future completes when this phrase
  /// finishes, when it is superseded before it starts, or when the
  /// queue is stopped.
  Future<void> enqueue(String text, {bool protected = false}) {
    final String phrase = text.trim();
    if (phrase.isEmpty) return Future<void>.value();

    if (_current?.text == phrase) return _current!.completer.future;
    if (_pendingProtected?.text == phrase) {
      return _pendingProtected!.completer.future;
    }
    if (_pendingNormal?.text == phrase) {
      return _pendingNormal!.completer.future;
    }

    final _SpeechRequest request = _SpeechRequest(phrase);
    if (_current == null) {
      _start(request);
    } else if (protected) {
      // A prompt queued before this praise is stale by the time the
      // praise has been earned, so it does not need to play after it.
      _pendingNormal?.complete();
      _pendingNormal = null;
      _pendingProtected?.complete();
      _pendingProtected = request;
    } else {
      // Latest wins for ordinary speech that has not started yet.
      // This keeps praise intact while preventing stale prompts
      // piling up behind it.
      _pendingNormal?.complete();
      _pendingNormal = request;
    }
    return request.completer.future;
  }

  /// Drop queued-but-not-started speech. Current speech keeps playing.
  void clearPending() {
    _pendingProtected?.complete();
    _pendingProtected = null;
    _pendingNormal?.complete();
    _pendingNormal = null;
  }

  /// Explicitly stop current and queued speech (mute/dispose only).
  Future<void> stop() async {
    _generation += 1;
    clearPending();
    final _SpeechRequest? current = _current;
    _current = null;
    current?.complete();
    try {
      await _stopper().timeout(const Duration(seconds: 1));
    } catch (_) {
      // A stuck platform stop must not block muting or disposal.
    }
  }

  void _start(_SpeechRequest request) {
    _current = request;
    final int generation = _generation;
    unawaited(_run(request, generation));
  }

  Future<void> _run(_SpeechRequest request, int generation) async {
    try {
      await _player(request.text).timeout(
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
    } finally {
      request.complete();
      if (generation == _generation && identical(_current, request)) {
        _current = null;
        final _SpeechRequest? next = _pendingProtected ?? _pendingNormal;
        if (identical(next, _pendingProtected)) {
          _pendingProtected = null;
        } else {
          _pendingNormal = null;
        }
        if (next != null) _start(next);
      }
    }
  }
}
