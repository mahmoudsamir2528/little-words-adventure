import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../data/words_data.dart';
import '../models/word.dart';
import '../services/audio/audio_service.dart';
import '../services/progress/progress_service.dart';
import '../services/progress/settings_service.dart';
import '../utils/app_colors.dart';
import '../utils/app_text_styles.dart';
import '../utils/constants.dart';
import '../widgets/game_bits.dart';
import '../widgets/illustration.dart';
import '../widgets/mascot_widget.dart';
import '../widgets/page_transitions.dart';
import '../widgets/pressable_scale.dart';
import '../widgets/world_decor.dart';

/// Letter Lagoon — ABC & Phonics Playground (Step 2b).
///
/// Two modes, both spoken and icon-driven (no reading required):
/// - **Explore:** big A–Z letter tiles. Tapping a letter shows it huge
///   with clean helper text ("A is for Apple") and plays a staged
///   sound -> letter -> example-word sequence with synced highlights.
/// - **Find it!:** Finn asks for a letter by sound ("Can you find B?")
///   and the child taps the right tile from four big choices. A star
///   per correct find; gentle encouragement (and a wiggle hint on the
///   right tile) on a miss. Five rounds per game.
class AbcPlaygroundScreen extends StatefulWidget {
  const AbcPlaygroundScreen({super.key});

  @override
  State<AbcPlaygroundScreen> createState() => _AbcPlaygroundScreenState();
}

enum _AbcMode { explore, find }

enum _LetterSequenceStage { sound, letter, example }

class _AbcPlaygroundScreenState extends State<AbcPlaygroundScreen> {
  static const int _totalRounds = 5;

  _AbcMode _mode = _AbcMode.explore;
  LetterWord? _selected;
  MascotExpression _finn = MascotExpression.happy;
  String _prompt = 'Tap a letter!';

  // Find-the-letter round state.
  LetterWord? _target;
  List<LetterWord> _options = const [];
  int _round = 0;
  int _roundStars = 0;
  int _hintCount = 0;
  bool _acceptingInput = true;
  bool _celebrating = false;
  String _praise = '';
  final List<String> _celebrationStickers = [];
  Timer? _revertTimer;
  AudioService? _audioService;
  bool _welcomed = false;
  _LetterSequenceStage? _sequenceStage;
  String? _sequenceLetter;
  int _sequenceToken = 0;

  @override
  void initState() {
    super.initState();
    // Finn welcomes the child out loud shortly after the game opens.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      Future<void>.delayed(const Duration(milliseconds: 600), () {
        if (!mounted || _welcomed || _mode != _AbcMode.explore) return;
        _welcomed = true;
        // If the child has already tapped a letter, do not let the
        // delayed welcome supersede the learning sequence.
        if (_selected == null) _audio.speak(_prompt);
      });
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _audioService = context.read<AudioService>();
  }

  @override
  void dispose() {
    _sequenceToken += 1;
    _sequenceStage = null;
    _sequenceLetter = null;
    // Drop stale queued speech/unstarted sequence segments; the
    // segment or praise already speaking is allowed to finish instead
    // of being clipped by navigation.
    _audioService?.clearPendingSpeech();
    _revertTimer?.cancel();
    super.dispose();
  }

  AudioService get _audio => context.read<AudioService>();
  ProgressService get _progress => context.read<ProgressService>();

  void _setFinn(MascotExpression expression, {int revertAfterMs = 0}) {
    _revertTimer?.cancel();
    setState(() => _finn = expression);
    if (revertAfterMs > 0) {
      _revertTimer = Timer(Duration(milliseconds: revertAfterMs), () {
        if (mounted) setState(() => _finn = MascotExpression.happy);
      });
    }
  }

  void _switchMode(_AbcMode mode) {
    if (mode == _mode) return;
    _sequenceToken += 1;
    _audio.clearPendingSpeech();
    _audio.playPop();
    setState(() {
      _mode = mode;
      _celebrating = false;
      _acceptingInput = true;
      _sequenceStage = null;
      _sequenceLetter = null;
    });
    if (mode == _AbcMode.find) {
      _roundStars = 0;
      _round = 0;
      _celebrationStickers.clear();
      _startFindRound();
    } else {
      setState(() {
        _finn = MascotExpression.happy;
        _prompt = 'Tap a letter!';
      });
      _audio.speak('Tap a letter!');
    }
  }

  void _onLetterTap(LetterWord letterWord) {
    final int token = ++_sequenceToken;
    setState(() {
      _selected = letterWord;
      _finn = MascotExpression.happy;
      _prompt = letterWord.helperText;
      _sequenceStage = null;
      _sequenceLetter = letterWord.letter;
    });
    _audio.speakSequence(
      letterWord.sequenceSegments,
      onStage: (int stageIndex) {
        if (!mounted || token != _sequenceToken || _mode != _AbcMode.explore) {
          return;
        }
        final _LetterSequenceStage stage =
            _LetterSequenceStage.values[stageIndex];
        setState(() {
          _sequenceStage = stage;
          _sequenceLetter = letterWord.letter;
          _prompt = switch (stage) {
            _LetterSequenceStage.sound => 'Listen…',
            _LetterSequenceStage.letter => letterWord.letter,
            _LetterSequenceStage.example => letterWord.word,
          };
        });
      },
      onFinished: (_) {
        if (!mounted || token != _sequenceToken) return;
        setState(() {
          _sequenceStage = null;
          _sequenceLetter = null;
          if (_mode == _AbcMode.explore) {
            _prompt = letterWord.helperText;
          }
        });
      },
    );
  }

  void _startFindRound() {
    final List<LetterWord> pool = List<LetterWord>.of(alphabetWords)..shuffle();
    final LetterWord target = pool.firstWhere(
      (letterWord) => letterWord != _target,
      orElse: () => pool.first,
    );
    final List<LetterWord> options = <LetterWord>[
      target,
      ...pool.where((letterWord) => letterWord != target).take(3),
    ]..shuffle();
    setState(() {
      _target = target;
      _options = options;
      _round += 1;
      _finn = MascotExpression.curious;
      _prompt = 'Can you find ${target.letter}?';
      _acceptingInput = true;
    });
    _audio.speak('Can you find ${target.letter}?');
  }

  void _replayPrompt() {
    final LetterWord? target = _target;
    if (target == null) return;
    _audio.speak('Can you find ${target.letter}?');
  }

  Future<void> _onOptionTap(LetterWord letterWord) async {
    if (!_acceptingInput || _target == null) return;
    if (letterWord == _target) {
      final bool calm = context.read<SettingsService>().calmMode;
      setState(() {
        _acceptingInput = false;
        _roundStars += 1;
        _celebrating = true;
        _celebrationStickers.clear();
        _praise =
            AppConstants.praisePhrases[math.Random().nextInt(
              AppConstants.praisePhrases.length,
            )];
        _finn = MascotExpression.cheer;
      });
      await celebrateHaptic(calm);
      _audio.playStar();
      final List<String> unlocked = await _progress.addStars(
        AppConstants.gameAbc,
      );
      if (!mounted) return;
      if (unlocked.isNotEmpty) {
        setState(() {
          _celebrationStickers
            ..clear()
            ..addAll(unlocked);
        });
        Future<void>.delayed(gentleDuration(620, calm), () {
          if (mounted) _audio.playStickerUnlock();
        });
      }
      Future<void>.delayed(gentleDuration(900, calm), () {
        if (mounted) _audio.speakPraise(_praise);
      });
      Future<void>.delayed(gentleDuration(1700, calm), () {
        if (!mounted) return;
        setState(() {
          _celebrating = false;
          _celebrationStickers.clear();
          _finn = MascotExpression.happy;
        });
        if (_round >= _totalRounds) {
          _showEndDialog();
        } else {
          _startFindRound();
        }
      });
    } else {
      setState(() => _hintCount += 1);
      _audio.playPop();
      _audio.speakPraise('Try again! You can do it!');
      _setFinn(MascotExpression.encourage, revertAfterMs: 1800);
    }
  }

  void _showEndDialog() {
    final bool calm = context.read<SettingsService>().calmMode;
    final Color accent = AppColors.islandColor(AppConstants.gameAbc, calm);
    showGentleDialog<void>(
      context: context,
      calm: calm,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const MascotWidget(
              expression: MascotExpression.cheer,
              size: 120,
              animate: false,
              motion: MascotMotion.celebrate,
            ),
            const SizedBox(height: 16),
            const Text(
              'You did it!',
              style: AppTextStyles.heading,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Text(
              'You found $_roundStars out of $_totalRounds letters!',
              style: AppTextStyles.bodySoft,
              textAlign: TextAlign.center,
            ),
          ],
        ),
        actionsAlignment: MainAxisAlignment.center,
        actions: [
          PressableScale(
            child: TextButton(
              onPressed: () {
                Navigator.of(context).pop();
                _switchMode(_AbcMode.explore);
              },
              child: const Text('Explore', style: AppTextStyles.body),
            ),
          ),
          PressableScale(
            child: FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.deep(accent, calm),
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(24),
                ),
                padding: const EdgeInsets.symmetric(
                  horizontal: 24,
                  vertical: 14,
                ),
              ),
              onPressed: () {
                Navigator.of(context).pop();
                _roundStars = 0;
                _round = 0;
                _celebrationStickers.clear();
                _startFindRound();
              },
              child: const Text('Play again', style: AppTextStyles.button),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final SettingsService settings = context.watch<SettingsService>();
    final bool calm = settings.calmMode;
    final Color accent = AppColors.islandColor(AppConstants.gameAbc, calm);
    final Color accentDeep = AppColors.deep(accent, calm);

    return Scaffold(
      backgroundColor: calm ? AppColors.calmCream : AppColors.cream,
      appBar: AppBar(
        title: Text(
          'Letter Lagoon',
          style: AppTextStyles.heading.copyWith(
            color: Colors.white,
            shadows: const [
              Shadow(
                color: Color(0x40000000),
                blurRadius: 3,
                offset: Offset(0, 1),
              ),
            ],
          ),
        ),
        backgroundColor: accentDeep,
        foregroundColor: Colors.white,
        elevation: 0,
        centerTitle: true,
      ),
      body: Stack(
        children: [
          Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 760),
              child: Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
                    child: IslandHeroBanner(
                      islandId: AppConstants.gameAbc,
                      baseColor: accent,
                    ),
                  ),
                  _buildFinnRow(calm),
                  const SizedBox(height: 10),
                  _buildModeToggle(accentDeep, calm),
                  const SizedBox(height: 10),
                  if (_mode == _AbcMode.explore)
                    Expanded(
                      child: _buildExplore(
                        accent,
                        accentDeep,
                        calm,
                        soundOn: settings.soundOn,
                      ),
                    )
                  else
                    Expanded(child: _buildFind(accent, accentDeep, calm)),
                ],
              ),
            ),
          ),
          if (_celebrating)
            CelebrationOverlay(
              praise: _praise,
              calm: calm,
              stickerIds: _celebrationStickers,
            ),
        ],
      ),
    );
  }

  Widget _buildFinnRow(bool calm) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 0),
      child: Row(
        children: [
          MascotWidget(expression: _finn, size: 96),
          const SizedBox(width: 14),
          Expanded(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
              decoration: BoxDecoration(
                color: AppColors.card(calm),
                borderRadius: BorderRadius.circular(24),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.08),
                    blurRadius: 10,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Text(_prompt, style: AppTextStyles.speechBubble),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildModeToggle(Color accent, bool calm) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Row(
        children: [
          Expanded(
            child: _ModeButton(
              label: 'Explore',
              active: _mode == _AbcMode.explore,
              activeColor: accent,
              calm: calm,
              onTap: () => _switchMode(_AbcMode.explore),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: _ModeButton(
              label: 'Find it!',
              active: _mode == _AbcMode.find,
              activeColor: accent,
              calm: calm,
              onTap: () => _switchMode(_AbcMode.find),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildExplore(
    Color accent,
    Color accentDeep,
    bool calm, {
    required bool soundOn,
  }) {
    final LetterWord selected = _selected ?? alphabetWords.first;
    final _LetterSequenceStage? stage =
        soundOn && _sequenceLetter == selected.letter ? _sequenceStage : null;
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: _LetterHero(
            letterWord: selected,
            accent: accent,
            accentDeep: accentDeep,
            calm: calm,
            stage: stage,
            onReplay: () => _onLetterTap(selected),
          ),
        ),
        const SizedBox(height: 12),
        Expanded(
          child: LayoutBuilder(
            builder: (context, constraints) {
              final int columns = constraints.maxWidth >= 640
                  ? 6
                  : constraints.maxWidth >= 480
                  ? 5
                  : 4;
              return GridView.builder(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: columns,
                  mainAxisSpacing: 12,
                  crossAxisSpacing: 12,
                ),
                itemCount: alphabetWords.length,
                itemBuilder: (context, index) {
                  final LetterWord letterWord = alphabetWords[index];
                  return _LetterTile(
                    letter: letterWord.letter,
                    emoji: letterWord.emoji,
                    imageAsset: letterWord.imageAsset,
                    selected: _selected == letterWord,
                    speaking:
                        soundOn &&
                        _sequenceStage == _LetterSequenceStage.letter &&
                        _sequenceLetter == letterWord.letter,
                    semanticsLabel:
                        'Letter ${letterWord.letter}, hear its sound and ${letterWord.word}',
                    accent: accent,
                    accentDeep: accentDeep,
                    calm: calm,
                    onTap: () => _onLetterTap(letterWord),
                  );
                },
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildFind(Color accent, Color accentDeep, bool calm) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Row(
            children: [
              Expanded(
                child: Row(
                  children: [
                    Text(
                      'Round $_round of $_totalRounds  •  ',
                      style: AppTextStyles.body,
                    ),
                    Icon(
                      Icons.star_rounded,
                      size: 22,
                      color: AppColors.star(calm),
                    ),
                    Text(' $_roundStars', style: AppTextStyles.body),
                  ],
                ),
              ),
              RoundIconButton(
                icon: Icons.volume_up_rounded,
                color: accentDeep,
                onPressed: _replayPrompt,
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Expanded(
          child: GridView.builder(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              mainAxisSpacing: 14,
              crossAxisSpacing: 14,
              mainAxisExtent: 190,
            ),
            itemCount: _options.length,
            itemBuilder: (context, index) {
              final LetterWord letterWord = _options[index];
              final bool isTarget = letterWord == _target;
              return _LetterTile(
                letter: letterWord.letter,
                emoji: null,
                big: true,
                accent: accent,
                accentDeep: accentDeep,
                calm: calm,
                wiggleKey: isTarget ? _hintCount : 0,
                onTap: () => _onOptionTap(letterWord),
              );
            },
          ),
        ),
      ],
    );
  }
}

/// Big two-choice toggle for the game modes.
class _ModeButton extends StatelessWidget {
  const _ModeButton({
    required this.label,
    required this.active,
    required this.activeColor,
    required this.calm,
    required this.onTap,
  });

  final String label;
  final bool active;
  final Color activeColor;
  final bool calm;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return PressableScale(
      onTap: onTap,
      semanticsLabel: label,
      selected: active,
      child: Container(
        height: 72,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: active ? activeColor : AppColors.card(calm),
          borderRadius: BorderRadius.circular(24),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.08),
              blurRadius: 8,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Text(
          label,
          style: AppTextStyles.body.copyWith(
            color: active ? Colors.white : AppColors.ink,
            fontWeight: FontWeight.w800,
            fontSize: 20,
            shadows: active
                ? const [
                    Shadow(
                      color: Color(0x40000000),
                      blurRadius: 2,
                      offset: Offset(0, 1),
                    ),
                  ]
                : null,
          ),
        ),
      ),
    );
  }
}

/// The big hero card for the selected letter (explore mode).
///
/// Tapping anywhere on the card replays the full sequence. The three
/// visual areas highlight in speech order: speaker/helper cue for the
/// sound, the big letter for the letter name, then the illustration
/// and example word. Highlights use border + soft background + a
/// tiny scale (never colour alone) and keep fixed geometry.
class _LetterHero extends StatelessWidget {
  const _LetterHero({
    required this.letterWord,
    required this.accent,
    required this.accentDeep,
    required this.calm,
    required this.stage,
    required this.onReplay,
  });

  final LetterWord letterWord;
  final Color accent;
  final Color accentDeep;
  final bool calm;
  final _LetterSequenceStage? stage;
  final VoidCallback onReplay;

  BoxDecoration _highlightDecoration(bool active, double radius) {
    return BoxDecoration(
      color: active
          ? accent.withValues(alpha: calm ? 0.16 : 0.20)
          : Colors.transparent,
      borderRadius: BorderRadius.circular(radius),
      boxShadow: active
          ? [
              BoxShadow(
                color: accent.withValues(alpha: calm ? 0.22 : 0.34),
                blurRadius: calm ? 10 : 14,
                spreadRadius: calm ? 0 : 1,
              ),
            ]
          : const [],
    );
  }

  // Foreground decoration keeps the ring from insetting fixed-size
  // hero slots, preserving the exact 148dp hero geometry.
  BoxDecoration _highlightForeground(bool active, double radius) {
    return BoxDecoration(
      borderRadius: BorderRadius.circular(radius),
      border: Border.all(
        color: active ? accentDeep : Colors.transparent,
        width: 4,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final bool reduceMotion =
        MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    final Duration highlightDuration = reduceMotion
        ? Duration.zero
        : Duration(milliseconds: calm ? 420 : 260);
    final double activeScale = reduceMotion ? 1.0 : (calm ? 1.015 : 1.035);

    return PressableScale(
      key: const ValueKey<String>('letter-hero-replay'),
      onTap: onReplay,
      semanticsLabel:
          'Hear letter ${letterWord.letter} and ${letterWord.word} again',
      child: TweenAnimationBuilder<double>(
        key: ValueKey<String>(letterWord.letter),
        tween: Tween<double>(begin: calm ? 0.992 : 0.94, end: 1.0),
        duration: Duration(milliseconds: calm ? 420 : 380),
        curve: calm ? Curves.easeOut : Curves.easeOutBack,
        builder: (context, value, child) =>
            Transform.scale(scale: value, child: child),
        child: Container(
          height: 148,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: BoxDecoration(
            color: AppColors.card(calm),
            borderRadius: BorderRadius.circular(28),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.10),
                blurRadius: 12,
                offset: const Offset(0, 5),
              ),
            ],
          ),
          child: LayoutBuilder(
            builder: (context, constraints) {
              final double letterSlotWidth = constraints.maxWidth < 340
                  ? 78
                  : 96;
              final bool letterActive = stage == _LetterSequenceStage.letter;
              final bool exampleActive = stage == _LetterSequenceStage.example;
              final bool soundActive = stage == _LetterSequenceStage.sound;
              return Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  SizedBox(
                    width: letterSlotWidth,
                    child: Center(
                      child: AnimatedScale(
                        scale: letterActive ? activeScale : 1.0,
                        duration: highlightDuration,
                        curve: Curves.easeOut,
                        child: AnimatedContainer(
                          key: const ValueKey<String>('letter-name-highlight'),
                          duration: highlightDuration,
                          curve: Curves.easeOut,
                          width: letterSlotWidth - 4,
                          height: 108,
                          alignment: Alignment.center,
                          decoration: _highlightDecoration(letterActive, 24),
                          foregroundDecoration: _highlightForeground(
                            letterActive,
                            24,
                          ),
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            alignment: Alignment.center,
                            child: Text(
                              letterWord.letter,
                              style: TextStyle(
                                fontSize: 84,
                                fontWeight: FontWeight.w900,
                                color: accentDeep,
                                height: 1.0,
                              ),
                              textAlign: TextAlign.center,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  Container(
                    width: 2,
                    margin: const EdgeInsets.symmetric(vertical: 14),
                    decoration: BoxDecoration(
                      color: accent.withValues(alpha: 0.22),
                      borderRadius: BorderRadius.circular(999),
                    ),
                  ),
                  Expanded(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        AnimatedScale(
                          scale: exampleActive ? activeScale : 1.0,
                          duration: highlightDuration,
                          curve: Curves.easeOut,
                          child: AnimatedContainer(
                            key: const ValueKey<String>(
                              'letter-example-highlight',
                            ),
                            duration: highlightDuration,
                            curve: Curves.easeOut,
                            height: 92,
                            decoration: _highlightDecoration(exampleActive, 24),
                            foregroundDecoration: _highlightForeground(
                              exampleActive,
                              24,
                            ),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                SizedBox(
                                  height: 58,
                                  child: Center(
                                    child: SoftIllustration(
                                      assetPath: letterWord.imageAsset,
                                      fallbackEmoji: letterWord.emoji,
                                      size: 58,
                                      borderRadius: 18,
                                      semanticsLabel: letterWord.word,
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 4),
                                SizedBox(
                                  height: 30,
                                  child: Center(
                                    child: FittedBox(
                                      fit: BoxFit.scaleDown,
                                      alignment: Alignment.center,
                                      child: Text(
                                        letterWord.word,
                                        style: AppTextStyles.heading.copyWith(
                                          height: 1.0,
                                        ),
                                        textAlign: TextAlign.center,
                                        maxLines: 1,
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 4),
                        SizedBox(
                          height: 28,
                          child: Center(
                            child: AnimatedScale(
                              scale: soundActive ? activeScale : 1.0,
                              duration: highlightDuration,
                              curve: Curves.easeOut,
                              child: AnimatedContainer(
                                key: const ValueKey<String>(
                                  'letter-sound-highlight',
                                ),
                                duration: highlightDuration,
                                curve: Curves.easeOut,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 5,
                                ),
                                decoration: BoxDecoration(
                                  color: accent.withValues(
                                    alpha: soundActive
                                        ? (calm ? 0.24 : 0.30)
                                        : 0.14,
                                  ),
                                  borderRadius: BorderRadius.circular(999),
                                  boxShadow: soundActive
                                      ? [
                                          BoxShadow(
                                            color: accent.withValues(
                                              alpha: calm ? 0.20 : 0.30,
                                            ),
                                            blurRadius: calm ? 8 : 12,
                                          ),
                                        ]
                                      : const [],
                                ),
                                foregroundDecoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(999),
                                  border: Border.all(
                                    color: soundActive
                                        ? accentDeep
                                        : Colors.transparent,
                                    width: 3,
                                  ),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Icon(
                                      Icons.volume_up_rounded,
                                      size: 18,
                                      color: accentDeep,
                                    ),
                                    const SizedBox(width: 6),
                                    Flexible(
                                      child: FittedBox(
                                        fit: BoxFit.scaleDown,
                                        alignment: Alignment.center,
                                        child: Text(
                                          letterWord.helperText,
                                          style: AppTextStyles.caption.copyWith(
                                            color: accentDeep,
                                            fontWeight: FontWeight.w800,
                                            height: 1.0,
                                          ),
                                          textAlign: TextAlign.center,
                                          maxLines: 1,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

/// One tappable letter tile. [wiggleKey] > 0 makes the tile do a
/// gentle hint wiggle (used for the right answer after a miss).
class _LetterTile extends StatelessWidget {
  const _LetterTile({
    required this.letter,
    required this.emoji,
    this.imageAsset,
    required this.accent,
    required this.accentDeep,
    required this.calm,
    required this.onTap,
    this.selected = false,
    this.speaking = false,
    this.semanticsLabel,
    this.big = false,
    this.wiggleKey = 0,
  });

  final String letter;
  final String? emoji;
  final String? imageAsset;
  final Color accent;
  final Color accentDeep;
  final bool calm;
  final VoidCallback onTap;
  final bool selected;
  final bool speaking;
  final String? semanticsLabel;
  final bool big;
  final int wiggleKey;

  @override
  Widget build(BuildContext context) {
    final Widget card = LayoutBuilder(
      builder: (context, constraints) {
        final double shortest = math.min(
          constraints.hasBoundedWidth ? constraints.maxWidth : 120,
          constraints.hasBoundedHeight ? constraints.maxHeight : 120,
        );
        final double emojiSlot = emoji == null
            ? 0
            : (shortest * 0.34).clamp(24.0, 38.0).toDouble();
        // Padding (16) + gap (2) + emoji slot + letter slot must fit
        // inside the tile's shortest side, especially on narrow
        // phones where an explore tile can be only ~73dp square.
        final double letterBudget = (shortest - 18 - emojiSlot) / 1.08;
        final double letterSize = big
            ? math.min(
                (shortest * 0.46).clamp(48.0, 78.0).toDouble(),
                letterBudget,
              )
            : math.min(
                (shortest * 0.44).clamp(28.0, 46.0).toDouble(),
                letterBudget,
              );
        return Container(
          width: double.infinity,
          height: double.infinity,
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: selected ? accent : AppColors.card(calm),
            borderRadius: BorderRadius.circular(24),
            boxShadow: [
              BoxShadow(
                color: speaking
                    ? AppColors.star(calm).withValues(alpha: 0.45)
                    : Colors.black.withValues(alpha: 0.10),
                blurRadius: speaking ? 16 : 10,
                spreadRadius: speaking ? 1 : 0,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          foregroundDecoration: BoxDecoration(
            borderRadius: BorderRadius.circular(24),
            border: Border.all(
              color: speaking ? AppColors.star(calm) : Colors.transparent,
              width: 4,
            ),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SizedBox(
                height: letterSize * 1.08,
                child: Center(
                  child: Text(
                    letter,
                    style: TextStyle(
                      fontSize: letterSize,
                      fontWeight: FontWeight.w900,
                      color: selected ? Colors.white : accentDeep,
                      height: 1.0,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ),
              ),
              if (emoji != null) ...[
                const SizedBox(height: 2),
                SizedBox(
                  width: emojiSlot,
                  height: emojiSlot,
                  child: Center(
                    child: SoftIllustration(
                      assetPath: imageAsset,
                      fallbackEmoji: emoji!,
                      size: emojiSlot,
                      borderRadius: emojiSlot * 0.30,
                    ),
                  ),
                ),
              ],
            ],
          ),
        );
      },
    );

    final Widget wiggled = wiggleKey > 0
        ? TweenAnimationBuilder<double>(
            key: ValueKey<int>(wiggleKey),
            tween: Tween<double>(begin: 0.0, end: 1.0),
            duration: Duration(milliseconds: calm ? 900 : 600),
            builder: (context, value, child) {
              final double angle =
                  math.sin(value * math.pi * 2) *
                  (calm ? 0.02 : 0.09) *
                  (1 - value);
              return Transform.rotate(angle: angle, child: child);
            },
            child: card,
          )
        : card;

    return PressableScale(
      onTap: onTap,
      semanticsLabel: semanticsLabel ?? 'Letter $letter',
      selected: selected,
      child: wiggled,
    );
  }
}
