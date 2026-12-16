import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../data/numbers_data.dart';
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
import '../widgets/world_decor.dart';

/// جزيرة الأرقام — Numbers Island.
///
/// A fully Arabic island (RTL layout, Eastern Arabic numerals
/// ٠١٢٣٤٥٦٧٨٩, Arabic voice) that helps a child who gets confused
/// with numbers: hear-and-tap the number, count objects, bigger/
/// smaller, visual add/subtract, and missing-number sequences.
/// No reading is required — Finn speaks every prompt, wrong answers
/// get gentle encouragement and a retry (never a buzzer), and after
/// two misses the correct card glows as a hint. Stars and stickers
/// use the same reward flow as every other island.
class NumbersIslandScreen extends StatefulWidget {
  const NumbersIslandScreen({super.key});

  @override
  State<NumbersIslandScreen> createState() => _NumbersIslandScreenState();
}

class _NumbersIslandScreenState extends State<NumbersIslandScreen> {
  AudioService? _audioService;
  bool _welcomed = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      Future<void>.delayed(const Duration(milliseconds: 600), () {
        if (!mounted || _welcomed) return;
        // Only greet while the hub is actually on screen. If the
        // child already tapped into a game, this welcome would sit
        // in front of that game's prompt in the speech queue and
        // delay (or, via a praise supersession, swallow) it — the
        // hear game is unplayable until its prompt is spoken.
        if (ModalRoute.of(context)?.isCurrent != true) return;
        _welcomed = true;
        context.read<AudioService>().speakArabic(
          'أهلاً بيك في جزيرة الأرقام! اختار لعبة يلّا نلعب!',
        );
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
    _audioService?.clearPendingSpeech();
    super.dispose();
  }

  void _openGame(NumberGameInfo game) {
    final AudioService audio = context.read<AudioService>();
    final bool calm = context.read<SettingsService>().calmMode;
    // Warm the speech engine up inside this tap: web browsers can
    // silently drop utterances issued outside a user gesture, and
    // the game screen's first prompt is spoken right after
    // navigation. Unlocking here (voice selected, silent unlock
    // utterance) is what makes that prompt audible.
    audio.warmUpSpeech(language: AudioService.arabicLanguage);
    audio.playPop();
    // No title speech here: it would occupy the speech queue's
    // single pending slot ahead of the game screen's first prompt,
    // and a praise queued in between could drop that prompt
    // entirely. The game screen speaks its prompt as soon as it
    // opens, which is what the child needs to start playing.
    Navigator.of(context).push(
      GentlePageRoute<void>(
        page: NumbersGameScreen(kind: game.kind),
        calm: calm,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final bool calm = context.watch<SettingsService>().calmMode;
    final Color accent = AppColors.islandColor(AppConstants.gameNumbers, calm);
    final Color accentDeep = AppColors.deep(accent, calm);

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: calm ? AppColors.calmCream : AppColors.cream,
        appBar: AppBar(
          title: Text(
            'جزيرة الأرقام',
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
        body: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 760),
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
                  child: IslandHeroBanner(
                    islandId: AppConstants.gameNumbers,
                    baseColor: accent,
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 14, 20, 0),
                  child: Row(
                    children: [
                      const MascotWidget(
                        expression: MascotExpression.happy,
                        size: 96,
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 18,
                            vertical: 14,
                          ),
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
                          child: const Text(
                            'يلّا نلعب بالأرقام! اختار لعبة 👇',
                            style: AppTextStyles.speechBubble,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                Expanded(
                  child: ListView.separated(
                    padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
                    itemCount: numberGames.length,
                    separatorBuilder: (context, index) =>
                        const SizedBox(height: 12),
                    itemBuilder: (context, index) {
                      final NumberGameInfo game = numberGames[index];
                      return _GameHubCard(
                        game: game,
                        calm: calm,
                        accent: accent,
                        accentDeep: accentDeep,
                        onTap: () => _openGame(game),
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _GameHubCard extends StatelessWidget {
  const _GameHubCard({
    required this.game,
    required this.calm,
    required this.accent,
    required this.accentDeep,
    required this.onTap,
  });

  final NumberGameInfo game;
  final bool calm;
  final Color accent;
  final Color accentDeep;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return PressableScale(
      onTap: onTap,
      semanticsLabel: '${game.titleAr}. ${game.subtitleAr}',
      child: Container(
        constraints: const BoxConstraints(minHeight: 92),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [accent, accentDeep],
          ),
          borderRadius: BorderRadius.circular(28),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.12),
              blurRadius: 12,
              offset: const Offset(0, 5),
            ),
          ],
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          child: Row(
            children: [
              Container(
                width: 64,
                height: 64,
                decoration: BoxDecoration(
                  color: AppColors.card(calm),
                  shape: BoxShape.circle,
                ),
                child: Center(
                  child: Text(
                    game.emoji,
                    style: const TextStyle(fontSize: 32, height: 1.0),
                  ),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      game.titleAr,
                      style: AppTextStyles.islandTitle.copyWith(
                        height: 1.1,
                        shadows: const [
                          Shadow(
                            color: Color(0x40000000),
                            blurRadius: 3,
                            offset: Offset(0, 1),
                          ),
                        ],
                      ),
                    ),
                    Text(
                      game.subtitleAr,
                      style: AppTextStyles.islandSubtitle.copyWith(
                        height: 1.1,
                        shadows: const [
                          Shadow(
                            color: Color(0x40000000),
                            blurRadius: 3,
                            offset: Offset(0, 1),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(
                Icons.play_circle_fill_rounded,
                size: 40,
                color: Colors.white,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// One Numbers Island mini-game: five rounds, a star per correct
/// answer, gentle retries, and a glowing hint after two misses.
class NumbersGameScreen extends StatefulWidget {
  const NumbersGameScreen({super.key, required this.kind});

  final NumberGameKind kind;

  @override
  State<NumbersGameScreen> createState() => _NumbersGameScreenState();
}

class _NumbersGameScreenState extends State<NumbersGameScreen> {
  static const int _totalRounds = 5;

  final NumberQuestionGenerator _generator = NumberQuestionGenerator();
  final math.Random _random = math.Random();

  NumberQuestion? _question;
  int _round = 0;
  int _roundStars = 0;
  int _misses = 0;
  bool _acceptingInput = true;
  bool _celebrating = false;
  String _praise = '';
  final List<String> _celebrationStickers = <String>[];
  MascotExpression _finn = MascotExpression.happy;

  /// Count game: object indexes in the order the child counted them.
  final List<int> _countedOrder = <int>[];

  /// Values tapped wrongly this round (for the gentle wiggle).
  final Map<int, int> _wrongTaps = <int, int>{};

  Timer? _revertTimer;
  AudioService? _audioService;

  NumberGameInfo get _info =>
      numberGames.firstWhere((game) => game.kind == widget.kind);

  AudioService get _audio => context.read<AudioService>();
  ProgressService get _progress => context.read<ProgressService>();

  @override
  void initState() {
    super.initState();
    _startRound(speakPrompt: false);
    // Speak the first prompt immediately, as one essential
    // utterance with the greeting. Two earlier failure modes made
    // this prompt silent on a real device: it sat in the speech
    // queue's single pending slot where a wrong tap's protected
    // praise could drop it, and it was issued from a 450ms timer —
    // outside any user gesture, where web browsers may drop
    // utterances without a sound or an error. Now the hub tap
    // warms the engine up inside the gesture, this prompt is
    // essential (praise cannot swallow it), the TTS layer retries
    // once if the utterance never starts, and _onChoiceTap replays
    // the hear prompt after every miss as a further safety net.
    final NumberQuestion? question = _question;
    if (question != null) {
      _audio.speakArabicEssential('يلّا نلعب! ${question.spokenPromptAr}');
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _audioService = context.read<AudioService>();
  }

  @override
  void dispose() {
    _audioService?.clearPendingSpeech();
    _revertTimer?.cancel();
    super.dispose();
  }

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
    final int round = _round + 1;
    final NumberQuestion question = _generator.generate(widget.kind, round);
    setState(() {
      _question = question;
      _round = round;
      _misses = 0;
      _countedOrder.clear();
      _wrongTaps.clear();
      _finn = MascotExpression.curious;
      _acceptingInput = true;
    });
    // Round prompts are essential: the child needs to hear what
    // to do, and praise from the previous round must never swallow
    // the next round's prompt.
    if (speakPrompt) _audio.speakArabicEssential(question.spokenPromptAr);
  }

  void _replayPrompt() {
    final NumberQuestion? question = _question;
    if (question == null) return;
    // The speaker tap is itself a user gesture: warm the engine
    // up inside it, then speak the prompt as essential so nothing
    // queued ahead of it can drop it.
    _audio.warmUpSpeech(language: AudioService.arabicLanguage);
    _audio.speakArabicEssential(question.spokenPromptAr);
  }

  String _correctSpeech(NumberQuestion question) {
    switch (question.kind) {
      case NumberGameKind.bigger:
        return question.groupsMode
            ? '$_praise دي المجموعة الأكبر!'
            : '$_praise الرقم ${numberNameAr(question.correctValue)} هو الأكبر!';
      case NumberGameKind.addSubtract:
        return '$_praise الناتج ${numberNameAr(question.correctValue)}!';
      case NumberGameKind.hear:
      case NumberGameKind.count:
      case NumberGameKind.missing:
        return '$_praise الرقم ${numberNameAr(question.correctValue)}!';
    }
  }

  Future<void> _onChoiceTap(int value) async {
    final NumberQuestion? question = _question;
    if (!_acceptingInput || question == null) return;
    if (value == question.correctValue) {
      final bool calm = context.read<SettingsService>().calmMode;
      setState(() {
        _acceptingInput = false;
        _roundStars += 1;
        _celebrating = true;
        _celebrationStickers.clear();
        _praise = numbersPraiseAr[_random.nextInt(numbersPraiseAr.length)];
        _finn = MascotExpression.cheer;
      });
      await celebrateHaptic(calm);
      _audio.playStar();
      final List<String> unlocked = await _progress.addStars(
        AppConstants.gameNumbers,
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
        if (mounted) _audio.speakArabicPraise(_correctSpeech(question));
      });
      Future<void>.delayed(gentleDuration(1900, calm), () {
        if (!mounted) return;
        setState(() {
          _celebrating = false;
          _celebrationStickers.clear();
          _finn = MascotExpression.happy;
        });
        if (_round >= _totalRounds) {
          _showEndDialog();
        } else {
          _startRound();
        }
      });
    } else {
      setState(() {
        _misses += 1;
        _wrongTaps[value] = (_wrongTaps[value] ?? 0) + 1;
      });
      _audio.playPop();
      _audio.speakArabicPraise(
        numbersTryAgainAr[_random.nextInt(numbersTryAgainAr.length)],
      );
      _setFinn(MascotExpression.encourage, revertAfterMs: 1800);
      if (question.kind == NumberGameKind.hear) {
        // The hear game lives or dies by its spoken prompt: a miss
        // may mean the prompt was never heard (a protected praise
        // can supersede a still-queued prompt), so always say the
        // number again after the encouragement.
        final int round = _round;
        Future<void>.delayed(const Duration(milliseconds: 1600), () {
          if (mounted &&
              _round == round &&
              _acceptingInput &&
              !_celebrating) {
            _replayPrompt();
          }
        });
      } else if (_misses == 2) {
        // Gentle hint after the second miss: the correct card glows
        // (see _NumeralChoiceCard.hinted), and the count game counts
        // along out loud so the child hears the path to the answer.
        if (question.kind == NumberGameKind.count) {
          _autoCountHint(question);
        } else {
          Future<void>.delayed(const Duration(milliseconds: 1500), () {
            if (mounted && _acceptingInput) _replayPrompt();
          });
        }
      }
    }
  }

  /// Count-game hint: Finn counts aloud while each object lights up
  /// in turn, synced through the speech sequence's stage callback.
  void _autoCountHint(NumberQuestion question) {
    final int count = question.objectCount!;
    final int round = _round;
    setState(() => _countedOrder.clear());
    _audio.speakSequence(
      List<String>.generate(count, (int i) => numberNameAr(i + 1)),
      language: AudioService.arabicLanguage,
      onStage: (int stage) {
        if (!mounted || _round != round || !_acceptingInput) return;
        setState(() {
          _countedOrder
            ..clear()
            ..addAll(List<int>.generate(stage + 1, (int i) => i));
        });
      },
    );
  }

  void _onObjectTap(int index) {
    if (!_acceptingInput) return;
    final int existing = _countedOrder.indexOf(index);
    if (existing >= 0) {
      // Tapping an already-counted object replays its count name.
      _audio.playPop();
      _audio.speakArabic(numberNameAr(existing + 1));
      return;
    }
    setState(() => _countedOrder.add(index));
    _audio.playPop();
    _audio.speakArabic(numberNameAr(_countedOrder.length));
  }

  void _playAgain() {
    setState(() {
      _roundStars = 0;
      _round = 0;
      _celebrationStickers.clear();
      _celebrating = false;
      _acceptingInput = true;
    });
    _startRound();
  }

  void _showEndDialog() {
    final bool calm = context.read<SettingsService>().calmMode;
    final Color accent = AppColors.islandColor(AppConstants.gameNumbers, calm);
    _audio.playCheer();
    _audio.speakArabicPraise('برافو! خلصت اللعبة كلها!');
    showGentleDialog<void>(
      context: context,
      calm: calm,
      barrierDismissible: false,
      builder: (context) => Directionality(
        textDirection: TextDirection.rtl,
        child: AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(28),
          ),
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
                'برافو! خلصت اللعبة!',
                style: AppTextStyles.heading,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),
              Text(
                'جمعت ${arabicNumeral(_roundStars)} نجوم من '
                '${arabicNumeral(_totalRounds)} ⭐',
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
                  Navigator.of(context).pop();
                },
                child: const Text('خلاص', style: AppTextStyles.body),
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
                child: const Text('العب تاني', style: AppTextStyles.button),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final bool calm = context.watch<SettingsService>().calmMode;
    final Color accent = AppColors.islandColor(AppConstants.gameNumbers, calm);
    final Color accentDeep = AppColors.deep(accent, calm);
    final NumberQuestion? question = _question;

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: calm ? AppColors.calmCream : AppColors.cream,
        appBar: AppBar(
          title: Text(
            _info.titleAr,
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
                        islandId: AppConstants.gameNumbers,
                        baseColor: accent,
                      ),
                    ),
                    _buildFinnRow(calm, question),
                    const SizedBox(height: 10),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      child: Row(
                        children: [
                          Expanded(
                            child: Row(
                              children: [
                                Flexible(
                                  child: FittedBox(
                                    fit: BoxFit.scaleDown,
                                    alignment: AlignmentDirectional.centerStart,
                                    child: Text(
                                      'الجولة ${arabicNumeral(_round)} من '
                                      '${arabicNumeral(_totalRounds)}  •  ',
                                      style: AppTextStyles.body,
                                    ),
                                  ),
                                ),
                                Icon(
                                  Icons.star_rounded,
                                  size: 22,
                                  color: AppColors.star(calm),
                                ),
                                Text(
                                  ' ${arabicNumeral(_roundStars)}',
                                  style: AppTextStyles.body,
                                ),
                              ],
                            ),
                          ),
                          RoundIconButton(
                            icon: Icons.volume_up_rounded,
                            color: accentDeep,
                            semanticsLabel: 'اسمع تاني',
                            onPressed: _replayPrompt,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    Expanded(
                      child: question == null
                          ? const SizedBox.shrink()
                          : SingleChildScrollView(
                              padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
                              child: Column(
                                children: [
                                  _buildQuestionArea(
                                    question,
                                    calm,
                                    accent,
                                    accentDeep,
                                  ),
                                  const SizedBox(height: 18),
                                  _buildChoices(
                                    question,
                                    calm,
                                    accent,
                                    accentDeep,
                                  ),
                                ],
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
                stickerIds: _celebrationStickers,
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildFinnRow(bool calm, NumberQuestion? question) {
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
              child: Text(
                question?.bubblePromptAr ?? 'يلّا نلعب!',
                style: AppTextStyles.speechBubble,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildQuestionArea(
    NumberQuestion question,
    bool calm,
    Color accent,
    Color accentDeep,
  ) {
    switch (question.kind) {
      case NumberGameKind.hear:
        return Column(
          children: [
            // The hear game is unplayable without its spoken
            // number, so its speaker is the biggest, clearest
            // target on the screen: a large pulsing button the
            // child can always find to hear the number again.
            _PulsingSpeakerButton(
              color: accentDeep,
              calm: calm,
              onPressed: _replayPrompt,
            ),
            const SizedBox(height: 10),
            Text(
              'اسمع الرقم',
              style: AppTextStyles.heading.copyWith(color: accentDeep),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 4),
            const Text(
              'دوس على السماعة واسمع الرقم، وبعدين دوس عليه تحت',
              style: AppTextStyles.bodySoft,
              textAlign: TextAlign.center,
            ),
          ],
        );
      case NumberGameKind.count:
        return _buildCountArea(question, calm, accent, accentDeep);
      case NumberGameKind.bigger:
        return const SizedBox.shrink();
      case NumberGameKind.addSubtract:
        return _buildAddSubtractArea(question, calm, accentDeep);
      case NumberGameKind.missing:
        return _buildMissingArea(question, calm, accent, accentDeep);
    }
  }

  Widget _buildCountArea(
    NumberQuestion question,
    bool calm,
    Color accent,
    Color accentDeep,
  ) {
    final int count = question.objectCount!;
    final bool allCounted = _countedOrder.length >= count;
    return Column(
      children: [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 16),
          decoration: BoxDecoration(
            color: AppColors.card(calm),
            borderRadius: BorderRadius.circular(28),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.08),
                blurRadius: 10,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Wrap(
            alignment: WrapAlignment.center,
            spacing: 10,
            runSpacing: 10,
            children: List<Widget>.generate(count, (int index) {
              final int countedAt = _countedOrder.indexOf(index);
              final bool counted = countedAt >= 0;
              return PressableScale(
                onTap: () => _onObjectTap(index),
                semanticsLabel: counted
                    ? 'رقم ${arabicNumeral(countedAt + 1)}'
                    : question.object!.nameAr,
                child: AnimatedContainer(
                  duration: Duration(milliseconds: calm ? 350 : 180),
                  width: 72,
                  height: 72,
                  decoration: BoxDecoration(
                    color: counted
                        ? AppColors.calmify(
                            const Color(0xFFFFF3D6),
                            calm,
                            amount: 0.35,
                          )
                        : AppColors.softSurface(calm),
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: counted
                          ? AppColors.star(calm)
                          : accent.withValues(alpha: 0.35),
                      width: counted ? 3.5 : 2,
                    ),
                  ),
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      Opacity(
                        opacity: counted ? 1.0 : 0.45,
                        child: Text(
                          question.object!.emoji,
                          style: TextStyle(
                            fontSize: counted ? 40 : 34,
                            height: 1.0,
                          ),
                        ),
                      ),
                      if (counted)
                        Positioned(
                          top: 2,
                          left: 2,
                          child: Container(
                            width: 24,
                            height: 24,
                            decoration: BoxDecoration(
                              color: accentDeep,
                              shape: BoxShape.circle,
                            ),
                            child: Center(
                              child: Text(
                                arabicNumeral(countedAt + 1),
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 13,
                                  height: 1.0,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              );
            }),
          ),
        ),
        const SizedBox(height: 10),
        Text(
          allCounted
              ? 'عدّيتهم كلهم! دوس على الرقم الصح 👇'
              : 'دوس على كل واحدة عشان تعدّها',
          style: AppTextStyles.bodySoft,
          textAlign: TextAlign.center,
        ),
      ],
    );
  }

  Widget _buildAddSubtractArea(
    NumberQuestion question,
    bool calm,
    Color accentDeep,
  ) {
    final int first = question.firstOperand!;
    final int second = question.secondOperand!;
    final String emoji = question.object!.emoji;

    Widget group(int n, {int crossedFrom = -1}) {
      return Wrap(
        alignment: WrapAlignment.center,
        spacing: 6,
        runSpacing: 6,
        children: List<Widget>.generate(n, (int i) {
          final bool crossed = crossedFrom >= 0 && i >= crossedFrom;
          return SizedBox(
            width: 52,
            height: 52,
            child: Stack(
              alignment: Alignment.center,
              children: [
                Opacity(
                  opacity: crossed ? 0.28 : 1.0,
                  child: Text(
                    emoji,
                    style: const TextStyle(fontSize: 38, height: 1.0),
                  ),
                ),
                if (crossed)
                  const Icon(
                    Icons.close_rounded,
                    size: 40,
                    color: Color(0xFFD9534F),
                  ),
              ],
            ),
          );
        }),
      );
    }

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 16),
      decoration: BoxDecoration(
        color: AppColors.card(calm),
        borderRadius: BorderRadius.circular(28),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.08),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: question.isAddition
          ? Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Flexible(child: group(first)),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  child: Text(
                    '+',
                    style: TextStyle(
                      fontSize: 44,
                      height: 1.0,
                      fontWeight: FontWeight.w900,
                      color: accentDeep,
                    ),
                  ),
                ),
                Flexible(child: group(second)),
              ],
            )
          : Column(
              children: [
                group(first, crossedFrom: first - second),
                const SizedBox(height: 8),
                Text(
                  'شيلنا ${arabicNumeral(second)}، فاضل كام؟',
                  style: AppTextStyles.bodySoft,
                  textAlign: TextAlign.center,
                ),
              ],
            ),
    );
  }

  Widget _buildMissingArea(
    NumberQuestion question,
    bool calm,
    Color accent,
    Color accentDeep,
  ) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 18),
      decoration: BoxDecoration(
        color: AppColors.card(calm),
        borderRadius: BorderRadius.circular(28),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.08),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Wrap(
        alignment: WrapAlignment.center,
        spacing: 10,
        runSpacing: 10,
        children: List<Widget>.generate(question.sequenceValues.length, (
          int i,
        ) {
          final bool isMissing = i == question.missingIndex;
          return Container(
            width: 64,
            height: 64,
            decoration: BoxDecoration(
              color: isMissing
                  ? AppColors.calmify(
                      const Color(0xFFFFF3D6),
                      calm,
                      amount: 0.35,
                    )
                  : AppColors.softSurface(calm),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(
                color: isMissing ? AppColors.star(calm) : accentDeep,
                width: isMissing ? 3.5 : 2,
              ),
            ),
            child: Center(
              child: Text(
                isMissing ? '؟' : arabicNumeral(question.sequenceValues[i]),
                style: TextStyle(
                  fontSize: 32,
                  height: 1.0,
                  fontWeight: FontWeight.w900,
                  color: isMissing ? accentDeep : AppColors.ink,
                ),
              ),
            ),
          );
        }),
      ),
    );
  }

  Widget _buildChoices(
    NumberQuestion question,
    bool calm,
    Color accent,
    Color accentDeep,
  ) {
    if (question.kind == NumberGameKind.bigger) {
      return Row(
        children: [
          Expanded(
            child: _BiggerChoiceCard(
              value: question.choices[0],
              question: question,
              calm: calm,
              accent: accent,
              accentDeep: accentDeep,
              hinted:
                  _misses >= 2 && question.choices[0] == question.correctValue,
              wiggleNonce: _wrongTaps[question.choices[0]] ?? 0,
              onTap: () => _onChoiceTap(question.choices[0]),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: _BiggerChoiceCard(
              value: question.choices[1],
              question: question,
              calm: calm,
              accent: accent,
              accentDeep: accentDeep,
              hinted:
                  _misses >= 2 && question.choices[1] == question.correctValue,
              wiggleNonce: _wrongTaps[question.choices[1]] ?? 0,
              onTap: () => _onChoiceTap(question.choices[1]),
            ),
          ),
        ],
      );
    }

    return Wrap(
      alignment: WrapAlignment.center,
      spacing: 14,
      runSpacing: 14,
      children: question.choices.map((int value) {
        return _NumeralChoiceCard(
          value: value,
          calm: calm,
          accent: accent,
          accentDeep: accentDeep,
          hinted: _misses >= 2 && value == question.correctValue,
          wiggleNonce: _wrongTaps[value] ?? 0,
          onTap: () => _onChoiceTap(value),
        );
      }).toList(),
    );
  }
}

/// A big tappable Eastern-Arabic numeral card. After two misses the
/// correct card glows gold ([hinted]); a wrong tap gives it a small
/// gentle wiggle (still in calm mode).
class _NumeralChoiceCard extends StatelessWidget {
  const _NumeralChoiceCard({
    required this.value,
    required this.calm,
    required this.accent,
    required this.accentDeep,
    required this.hinted,
    required this.wiggleNonce,
    required this.onTap,
  });

  final int value;
  final bool calm;
  final Color accent;
  final Color accentDeep;
  final bool hinted;
  final int wiggleNonce;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return _GentleWiggle(
      nonce: wiggleNonce,
      calm: calm,
      child: PressableScale(
        onTap: onTap,
        semanticsLabel: 'رقم ${arabicNumeral(value)}',
        child: AnimatedContainer(
          duration: Duration(milliseconds: calm ? 400 : 200),
          width: 104,
          height: 104,
          decoration: BoxDecoration(
            color: hinted
                ? AppColors.calmify(const Color(0xFFFFF3D6), calm, amount: 0.3)
                : AppColors.card(calm),
            borderRadius: BorderRadius.circular(28),
            border: Border.all(
              color: hinted ? AppColors.star(calm) : accent,
              width: hinted ? 4 : 2.5,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.10),
                blurRadius: 10,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Stack(
            alignment: Alignment.center,
            children: [
              Text(
                arabicNumeral(value),
                style: TextStyle(
                  fontSize: 46,
                  height: 1.0,
                  fontWeight: FontWeight.w900,
                  color: accentDeep,
                ),
              ),
              if (hinted)
                Positioned(
                  top: 6,
                  left: 6,
                  child: Icon(
                    Icons.star_rounded,
                    size: 22,
                    color: AppColors.star(calm),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// One side of the مين أكبر comparison: a pictured group in early
/// rounds, a bare numeral later.
class _BiggerChoiceCard extends StatelessWidget {
  const _BiggerChoiceCard({
    required this.value,
    required this.question,
    required this.calm,
    required this.accent,
    required this.accentDeep,
    required this.hinted,
    required this.wiggleNonce,
    required this.onTap,
  });

  final int value;
  final NumberQuestion question;
  final bool calm;
  final Color accent;
  final Color accentDeep;
  final bool hinted;
  final int wiggleNonce;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return _GentleWiggle(
      nonce: wiggleNonce,
      calm: calm,
      child: PressableScale(
        onTap: onTap,
        semanticsLabel: question.groupsMode
            ? 'مجموعة فيها ${arabicNumeral(value)}'
            : 'رقم ${arabicNumeral(value)}',
        child: AnimatedContainer(
          duration: Duration(milliseconds: calm ? 400 : 200),
          constraints: const BoxConstraints(minHeight: 150),
          decoration: BoxDecoration(
            color: hinted
                ? AppColors.calmify(const Color(0xFFFFF3D6), calm, amount: 0.3)
                : AppColors.card(calm),
            borderRadius: BorderRadius.circular(28),
            border: Border.all(
              color: hinted ? AppColors.star(calm) : accent,
              width: hinted ? 4 : 2.5,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.10),
                blurRadius: 10,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 16),
            child: Center(
              child: question.groupsMode
                  ? Wrap(
                      alignment: WrapAlignment.center,
                      spacing: 6,
                      runSpacing: 6,
                      children: List<Widget>.generate(
                        value,
                        (int i) => Text(
                          question.object!.emoji,
                          style: const TextStyle(fontSize: 36, height: 1.0),
                        ),
                      ),
                    )
                  : Text(
                      arabicNumeral(value),
                      style: TextStyle(
                        fontSize: 56,
                        height: 1.0,
                        fontWeight: FontWeight.w900,
                        color: accentDeep,
                      ),
                    ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Small side-to-side wiggle after a wrong tap. Runs only when
/// [nonce] changes and never in calm mode.
class _GentleWiggle extends StatefulWidget {
  const _GentleWiggle({
    required this.nonce,
    required this.calm,
    required this.child,
  });

  final int nonce;
  final bool calm;
  final Widget child;

  @override
  State<_GentleWiggle> createState() => _GentleWiggleState();
}

/// A large, gently pulsing speaker button for the hear game.
///
/// The hear game lives or dies by its spoken number, so the replay
/// control is oversized with a soft expanding ring that draws the
/// child's eye (and finger) to it. Calm Mode keeps it still.
class _PulsingSpeakerButton extends StatefulWidget {
  const _PulsingSpeakerButton({
    required this.color,
    required this.calm,
    required this.onPressed,
  });

  final Color color;
  final bool calm;
  final VoidCallback onPressed;

  @override
  State<_PulsingSpeakerButton> createState() => _PulsingSpeakerButtonState();
}

class _PulsingSpeakerButtonState extends State<_PulsingSpeakerButton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1600),
    );
    if (!widget.calm) _controller.repeat();
  }

  @override
  void didUpdateWidget(covariant _PulsingSpeakerButton oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.calm) {
      _controller.stop();
    } else if (!_controller.isAnimating) {
      _controller.repeat();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 132,
      height: 132,
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, child) {
          final double t = widget.calm ? 0 : _controller.value;
          return Stack(
            alignment: Alignment.center,
            children: [
              Container(
                width: 104 + (28 * t),
                height: 104 + (28 * t),
                decoration: BoxDecoration(
                  color: widget.color.withValues(alpha: 0.18 * (1 - t)),
                  shape: BoxShape.circle,
                ),
              ),
              child!,
            ],
          );
        },
        child: PressableScale(
          child: Container(
            width: 104,
            height: 104,
            decoration: BoxDecoration(
              color: widget.color,
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.16),
                  blurRadius: 14,
                  offset: const Offset(0, 6),
                ),
              ],
            ),
            child: IconButton(
              tooltip: 'اسمع الرقم',
              icon: const Icon(
                Icons.volume_up_rounded,
                size: 52,
                color: Colors.white,
              ),
              onPressed: widget.onPressed,
            ),
          ),
        ),
      ),
    );
  }
}

class _GentleWiggleState extends State<_GentleWiggle>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 420),
    );
  }

  @override
  void didUpdateWidget(covariant _GentleWiggle oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!widget.calm && widget.nonce != oldWidget.nonce && widget.nonce > 0) {
      _controller.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (widget.calm) return widget.child;
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        final double t = _controller.value;
        final double dx = math.sin(t * math.pi * 4) * 6 * (1 - t);
        return Transform.translate(offset: Offset(dx, 0), child: child);
      },
      child: widget.child,
    );
  }
}
