import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../data/categories_data.dart';
import '../models/word.dart';
import '../services/audio/audio_service.dart';
import '../services/progress/progress_service.dart';
import '../services/progress/settings_service.dart';
import '../utils/app_colors.dart';
import '../utils/app_text_styles.dart';
import '../utils/constants.dart';
import '../widgets/game_bits.dart';
import '../widgets/mascot_widget.dart';
import '../widgets/page_transitions.dart';
import '../widgets/pressable_scale.dart';
import '../widgets/word_tile.dart';
import '../widgets/world_decor.dart';

/// Listening Lake — Listen & Tap Adventure (Step 2c).
///
/// Finn says a word out loud ("Find the Cat!") and the child taps
/// the matching picture card. The word pool reuses the Word Woods
/// categories (animals, colours, fruits, numbers) so the words and
/// pronunciation stay consistent across games. Difficulty ramps
/// gently: rounds 1–2 offer 2 choices, rounds 3–4 offer 3, and
/// round 5 offers 4. A star per correct find; a gentle "Try again!"
/// (and a wiggle hint on the right card) on a miss — never a buzzer.
/// Five rounds per game.
class ListeningLakeScreen extends StatefulWidget {
  const ListeningLakeScreen({super.key});

  @override
  State<ListeningLakeScreen> createState() => _ListeningLakeScreenState();
}

class _ListeningLakeScreenState extends State<ListeningLakeScreen> {
  static const int _totalRounds = 5;

  MascotExpression _finn = MascotExpression.happy;
  String _prompt = 'Listen and tap!';

  Word? _target;
  List<Word> _options = const [];
  int _round = 0;
  int _roundStars = 0;
  int _hintCount = 0;
  bool _acceptingInput = true;
  bool _celebrating = false;
  String _praise = '';
  final List<String> _newStickers = [];
  Timer? _revertTimer;
  AudioService? _audioService;
  bool _welcomed = false;

  /// All everyday words, flattened from the four Word Woods
  /// categories (32 words: animals, colours, fruits, numbers).
  static List<Word> get _pool =>
      wordCategories.expand((category) => category.words).toList();

  /// Gentle difficulty ramp: 2 choices at first, then 3, then 4.
  static int _optionCountForRound(int round) {
    if (round <= 2) return 2;
    if (round <= 4) return 3;
    return 4;
  }

  @override
  void initState() {
    super.initState();
    // The first round is set up right away (so the cards are visible),
    // but its spoken cue waits until after Finn's welcome.
    _startRound(speakPrompt: false);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      Future<void>.delayed(const Duration(milliseconds: 600), () {
        if (!mounted || _welcomed) return;
        _welcomed = true;
        _audio.speak('Listen and tap!');
        Future<void>.delayed(const Duration(milliseconds: 1800), () {
          // Only speak the first cue if the child is still on round 1
          // and not mid-celebration (they may have answered already).
          if (mounted && _round == 1 && !_celebrating && _acceptingInput) {
            _replayPrompt();
          }
        });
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
    // Drop only a stale queued prompt; praise already speaking is
    // allowed to finish instead of being clipped by navigation.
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

  void _startRound({bool speakPrompt = true}) {
    final List<Word> pool = List<Word>.of(_pool)..shuffle();
    final Word target = pool.firstWhere(
      (word) => word != _target,
      orElse: () => pool.first,
    );
    final int round = _round + 1;
    final int optionCount = _optionCountForRound(round);
    final List<Word> options = <Word>[
      target,
      ...pool.where((word) => word != target).take(optionCount - 1),
    ]..shuffle();
    setState(() {
      _target = target;
      _options = options;
      _round = round;
      _finn = MascotExpression.curious;
      _prompt = 'Find the ${target.text}!';
      _acceptingInput = true;
    });
    if (speakPrompt) _audio.speak('Find the ${target.text}!');
  }

  void _replayPrompt() {
    final Word? target = _target;
    if (target == null) return;
    _audio.speak('Find the ${target.text}!');
  }

  Future<void> _onOptionTap(Word word) async {
    if (!_acceptingInput || _target == null) return;
    if (word == _target) {
      final bool calm = context.read<SettingsService>().calmMode;
      setState(() {
        _acceptingInput = false;
        _roundStars += 1;
        _celebrating = true;
        _praise =
            AppConstants.praisePhrases[math.Random().nextInt(
              AppConstants.praisePhrases.length,
            )];
        _finn = MascotExpression.cheer;
      });
      await celebrateHaptic(calm);
      _audio.playStar();
      final List<String> unlocked = await _progress.addStars(
        AppConstants.gameListen,
      );
      if (!mounted) return;
      if (unlocked.isNotEmpty) {
        setState(() => _newStickers.addAll(unlocked));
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
          _finn = MascotExpression.happy;
        });
        if (_round >= _totalRounds) {
          _showEndDialog();
        } else {
          _startRound();
        }
      });
    } else {
      setState(() => _hintCount += 1);
      _audio.playPop();
      _audio.speakPraise('Try again! You can do it!');
      _setFinn(MascotExpression.encourage, revertAfterMs: 1800);
    }
  }

  void _playAgain() {
    setState(() {
      _roundStars = 0;
      _round = 0;
      _newStickers.clear();
      _celebrating = false;
      _acceptingInput = true;
    });
    _startRound();
  }

  void _showEndDialog() {
    final bool calm = context.read<SettingsService>().calmMode;
    final Color accent = AppColors.islandColor(AppConstants.gameListen, calm);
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
              'You found $_roundStars out of $_totalRounds words!',
              style: AppTextStyles.bodySoft,
              textAlign: TextAlign.center,
            ),
            if (_newStickers.isNotEmpty) ...[
              const SizedBox(height: 14),
              StickerUnlockNotice(stickerIds: _newStickers, calm: calm),
            ],
          ],
        ),
        actionsAlignment: MainAxisAlignment.center,
        actions: [
          PressableScale(
            child: TextButton(
              onPressed: () {
                Navigator.of(context).pop();
                Navigator.of(context).pop();
              },
              child: const Text('Done', style: AppTextStyles.body),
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
                _playAgain();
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
    final bool calm = context.watch<SettingsService>().calmMode;
    final Color accent = AppColors.islandColor(AppConstants.gameListen, calm);
    final Color accentDeep = AppColors.deep(accent, calm);

    return Scaffold(
      backgroundColor: calm ? AppColors.calmCream : AppColors.cream,
      appBar: AppBar(
        title: Text(
          'Listening Lake',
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
          // Gentle lake waves along the bottom edge (non-interactive).
          // They drift almost imperceptibly, and stay still in calm
          // mode.
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            height: 90,
            child: IgnorePointer(
              child: AmbientDrift(
                calm: calm,
                child: _LakeWaves(calm: calm),
              ),
            ),
          ),
          Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 760),
              child: Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
                    child: IslandHeroBanner(
                      islandId: AppConstants.gameListen,
                      baseColor: accent,
                    ),
                  ),
                  _buildFinnRow(calm),
                  const SizedBox(height: 10),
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
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
                      child: LayoutBuilder(
                        builder: (context, constraints) {
                          const double gap = 14;
                          final int rows = _options.length <= 2 ? 1 : 2;
                          final double tileWidth =
                              ((constraints.maxWidth - gap) / 2)
                                  .clamp(72.0, 220.0)
                                  .toDouble();
                          final double tileHeight =
                              ((constraints.maxHeight - (rows - 1) * gap) /
                                      rows)
                                  .clamp(132.0, 196.0)
                                  .toDouble();
                          // Wrap centres the orphan card in a 3-choice
                          // round and centres 2 choices vertically;
                          // a fixed 2-column grid left both unbalanced.
                          final Widget options = Wrap(
                            alignment: WrapAlignment.center,
                            runAlignment: WrapAlignment.center,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            spacing: gap,
                            runSpacing: gap,
                            children: _options.map((word) {
                              final bool isTarget = word == _target;
                              return SizedBox(
                                width: tileWidth,
                                height: tileHeight,
                                child: WordTile(
                                  word: word,
                                  categoryId: word.category,
                                  color: accent,
                                  wiggleKey: isTarget ? _hintCount : 0,
                                  onTap: () => _onOptionTap(word),
                                ),
                              );
                            }).toList(),
                          );
                          final double neededHeight =
                              (tileHeight * rows) + ((rows - 1) * gap);
                          if (neededHeight <= constraints.maxHeight) {
                            return Center(child: options);
                          }
                          // Very short landscape/web windows scroll
                          // instead of squeezing cards below a usable
                          // touch target or clipping their labels.
                          return SingleChildScrollView(
                            child: ConstrainedBox(
                              constraints: BoxConstraints(
                                minHeight: constraints.maxHeight,
                              ),
                              child: Center(child: options),
                            ),
                          );
                        },
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          if (_celebrating)
            CelebrationOverlay(
              praise: _praise,
              calm: calm,
              stickerIds: _newStickers,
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
}

/// Two soft wave lines with a few bubbles along the bottom of the
/// Listening Lake screen — a calm lake accent, never interactive.
class _LakeWaves extends StatelessWidget {
  const _LakeWaves({required this.calm});

  final bool calm;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: _LakeWavesPainter(calm: calm),
      child: const SizedBox.expand(),
    );
  }
}

class _LakeWavesPainter extends CustomPainter {
  const _LakeWavesPainter({required this.calm});

  final bool calm;

  @override
  void paint(Canvas canvas, Size size) {
    final Color waveColor = (calm ? AppColors.lakeCalm : AppColors.lake)
        .withValues(alpha: 0.35);
    final Paint stroke = Paint()
      ..color = waveColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4
      ..strokeCap = StrokeCap.round;
    for (int row = 0; row < 2; row++) {
      final double y = size.height * (0.35 + row * 0.28);
      final Path wave = Path()..moveTo(-4, y);
      for (double x = 0; x <= size.width + 4; x += 8) {
        wave.lineTo(x, y + math.sin((x / size.width) * math.pi * 2) * 5);
      }
      canvas.drawPath(wave, stroke);
    }
    final Paint bubble = Paint()
      ..color = waveColor
      ..style = PaintingStyle.fill;
    canvas.drawCircle(Offset(size.width * 0.15, size.height * 0.22), 5, bubble);
    canvas.drawCircle(Offset(size.width * 0.55, size.height * 0.14), 4, bubble);
    canvas.drawCircle(Offset(size.width * 0.85, size.height * 0.25), 6, bubble);
  }

  @override
  bool shouldRepaint(covariant _LakeWavesPainter oldDelegate) =>
      oldDelegate.calm != calm;
}
