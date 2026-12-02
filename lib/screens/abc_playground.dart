import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../data/stickers_data.dart';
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
import '../widgets/world_decor.dart';

/// Letter Lagoon — ABC & Phonics Playground (Step 2b).
///
/// Two modes, both spoken and icon-driven (no reading required):
/// - **Explore:** big A–Z letter tiles. Tapping a letter shows it huge
///   with its phonics word ("A! Apple!") and says it out loud.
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
  final List<String> _newStickers = [];
  Timer? _revertTimer;
  bool _welcomed = false;

  @override
  void initState() {
    super.initState();
    // Finn welcomes the child out loud shortly after the game opens.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      Future<void>.delayed(const Duration(milliseconds: 600), () {
        if (!mounted || _welcomed) return;
        _welcomed = true;
        _audio.speak(_prompt);
      });
    });
  }

  @override
  void dispose() {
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
    _audio.playPop();
    setState(() {
      _mode = mode;
      _celebrating = false;
      _acceptingInput = true;
    });
    if (mode == _AbcMode.find) {
      _roundStars = 0;
      _round = 0;
      _newStickers.clear();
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
    setState(() {
      _selected = letterWord;
      _finn = MascotExpression.happy;
      _prompt = '${letterWord.letter}! ${letterWord.word}!';
    });
    _audio.speak('${letterWord.letter}! ${letterWord.word}!');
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
      _newStickers.addAll(unlocked);
      Future<void>.delayed(gentleDuration(900, calm), () {
        if (mounted) _audio.speak(_praise);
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
          _startFindRound();
        }
      });
    } else {
      setState(() => _hintCount += 1);
      _audio.playPop();
      _audio.speak('Try again! You can do it!');
      _setFinn(MascotExpression.encourage, revertAfterMs: 1800);
    }
  }

  void _showEndDialog() {
    final String stickerLine = _newStickers.isEmpty
        ? ''
        : '\nNew sticker: ${_newStickers.map((id) => allStickers.firstWhere((s) => s.id == id).name).join(', ')}!';
    showGentleDialog<void>(
      context: context,
      calm: context.read<SettingsService>().calmMode,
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
            ),
            const SizedBox(height: 16),
            const Text(
              'You did it!',
              style: AppTextStyles.heading,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Text(
              'You found $_roundStars out of $_totalRounds letters!$stickerLine',
              style: AppTextStyles.bodySoft,
              textAlign: TextAlign.center,
            ),
          ],
        ),
        actionsAlignment: MainAxisAlignment.center,
        actions: [
          TextButton(
            onPressed: () {
              Navigator.of(context).pop();
              _switchMode(_AbcMode.explore);
            },
            child: const Text('Explore', style: AppTextStyles.body),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.lagoon,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(24),
              ),
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
            ),
            onPressed: () {
              Navigator.of(context).pop();
              _roundStars = 0;
              _round = 0;
              _newStickers.clear();
              _startFindRound();
            },
            child: const Text('Play again', style: AppTextStyles.button),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final bool calm = context.watch<SettingsService>().calmMode;
    final Color accent = AppColors.islandColor(AppConstants.gameAbc, calm);
    final Color accentDeep = Color.lerp(accent, Colors.black, 0.18) ?? accent;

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
          Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
                child: IslandHeroBanner(
                  islandId: AppConstants.gameAbc,
                  baseColor: accent,
                ),
              ),
              _buildFinnRow(),
              const SizedBox(height: 10),
              _buildModeToggle(accent),
              const SizedBox(height: 10),
              if (_mode == _AbcMode.explore)
                Expanded(child: _buildExplore(accent, accentDeep))
              else
                Expanded(child: _buildFind(accent, accentDeep)),
            ],
          ),
          if (_celebrating) CelebrationOverlay(praise: _praise, calm: calm),
        ],
      ),
    );
  }

  Widget _buildFinnRow() {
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
                color: Colors.white,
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

  Widget _buildModeToggle(Color accent) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Row(
        children: [
          Expanded(
            child: _ModeButton(
              label: 'Explore',
              active: _mode == _AbcMode.explore,
              activeColor: accent,
              onTap: () => _switchMode(_AbcMode.explore),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: _ModeButton(
              label: 'Find it!',
              active: _mode == _AbcMode.find,
              activeColor: accent,
              onTap: () => _switchMode(_AbcMode.find),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildExplore(Color accent, Color accentDeep) {
    final LetterWord selected = _selected ?? alphabetWords.first;
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: _LetterHero(
            letterWord: selected,
            accent: accent,
            accentDeep: accentDeep,
          ),
        ),
        const SizedBox(height: 12),
        Expanded(
          child: GridView.builder(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 4,
              mainAxisSpacing: 12,
              crossAxisSpacing: 12,
            ),
            itemCount: alphabetWords.length,
            itemBuilder: (context, index) {
              final LetterWord letterWord = alphabetWords[index];
              return _LetterTile(
                letter: letterWord.letter,
                emoji: letterWord.emoji,
                selected: _selected == letterWord,
                accent: accent,
                accentDeep: accentDeep,
                onTap: () => _onLetterTap(letterWord),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildFind(Color accent, Color accentDeep) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  'Round $_round of $_totalRounds  •  ⭐ $_roundStars',
                  style: AppTextStyles.body,
                ),
              ),
              RoundIconButton(
                icon: Icons.volume_up_rounded,
                color: accent,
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
              childAspectRatio: 1.15,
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
    required this.onTap,
  });

  final String label;
  final bool active;
  final Color activeColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 56,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: active ? activeColor : Colors.white,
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
class _LetterHero extends StatelessWidget {
  const _LetterHero({
    required this.letterWord,
    required this.accent,
    required this.accentDeep,
  });

  final LetterWord letterWord;
  final Color accent;
  final Color accentDeep;

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      key: ValueKey<String>(letterWord.letter),
      tween: Tween<double>(begin: 0.6, end: 1.0),
      duration: const Duration(milliseconds: 450),
      curve: Curves.elasticOut,
      builder: (context, value, child) =>
          Transform.scale(scale: value, child: child),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(28),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.10),
              blurRadius: 12,
              offset: const Offset(0, 5),
            ),
          ],
        ),
        child: Row(
          children: [
            Text(
              letterWord.letter,
              style: TextStyle(
                fontSize: 84,
                fontWeight: FontWeight.w900,
                color: accentDeep,
                height: 1.0,
              ),
            ),
            const SizedBox(width: 18),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  SoftIllustration(
                    assetPath: letterWord.imageAsset,
                    fallbackEmoji: letterWord.emoji,
                    size: 76,
                    borderRadius: 24,
                    semanticsLabel: letterWord.word,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    letterWord.word,
                    style: AppTextStyles.heading,
                    textAlign: TextAlign.left,
                  ),
                  Text(
                    'Sound: ${letterWord.phonics}',
                    style: AppTextStyles.caption,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// One tappable letter tile. [wiggleKey] > 0 makes the tile do a
/// gentle hint wiggle (used for the right answer after a miss).
class _LetterTile extends StatefulWidget {
  const _LetterTile({
    required this.letter,
    required this.emoji,
    required this.accent,
    required this.accentDeep,
    required this.onTap,
    this.selected = false,
    this.big = false,
    this.wiggleKey = 0,
  });

  final String letter;
  final String? emoji;
  final Color accent;
  final Color accentDeep;
  final VoidCallback onTap;
  final bool selected;
  final bool big;
  final int wiggleKey;

  @override
  State<_LetterTile> createState() => _LetterTileState();
}

class _LetterTileState extends State<_LetterTile> {
  double _scale = 1.0;

  @override
  Widget build(BuildContext context) {
    final Widget card = Container(
      decoration: BoxDecoration(
        color: widget.selected ? widget.accent : Colors.white,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.10),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            widget.letter,
            style: TextStyle(
              fontSize: widget.big ? 64 : 34,
              fontWeight: FontWeight.w900,
              color: widget.selected ? Colors.white : widget.accentDeep,
              height: 1.0,
            ),
          ),
          if (widget.emoji != null) ...[
            const SizedBox(height: 2),
            Text(widget.emoji!, style: const TextStyle(fontSize: 22)),
          ],
        ],
      ),
    );

    final Widget wiggled = widget.wiggleKey > 0
        ? TweenAnimationBuilder<double>(
            key: ValueKey<int>(widget.wiggleKey),
            tween: Tween<double>(begin: 0.0, end: 1.0),
            duration: const Duration(milliseconds: 600),
            builder: (context, value, child) {
              final double angle =
                  math.sin(value * math.pi * 2) * 0.09 * (1 - value);
              return Transform.rotate(angle: angle, child: child);
            },
            child: card,
          )
        : card;

    return GestureDetector(
      onTapDown: (_) => setState(() => _scale = 0.92),
      onTapUp: (_) => setState(() => _scale = 1.0),
      onTapCancel: () => setState(() => _scale = 1.0),
      onTap: widget.onTap,
      child: AnimatedScale(
        scale: _scale,
        duration: const Duration(milliseconds: 120),
        child: wiggled,
      ),
    );
  }
}
