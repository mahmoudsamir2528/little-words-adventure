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
import '../widgets/big_button.dart';
import '../widgets/game_bits.dart';
import '../widgets/illustration.dart';
import '../widgets/mascot_widget.dart';
import '../widgets/page_transitions.dart';
import '../widgets/pressable_scale.dart';
import '../widgets/word_tile.dart';
import '../widgets/world_decor.dart';

/// Word Woods — Everyday Words World (Step 2b).
///
/// Four categories (Animals, Colors, Fruits, Numbers 1–10). Each
/// category opens a big word grid: tap a card and Finn says the word
/// out loud. Every category also has a "Listen & Find" round — hear a
/// word, tap its card — with a star per correct find. Visiting every
/// word in a category earns a bonus star. Everything is spoken and
/// icon-driven (no reading required).
class WordsWorldScreen extends StatefulWidget {
  const WordsWorldScreen({super.key});

  @override
  State<WordsWorldScreen> createState() => _WordsWorldScreenState();
}

class _WordsWorldScreenState extends State<WordsWorldScreen> {
  bool _welcomed = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      Future<void>.delayed(const Duration(milliseconds: 600), () {
        if (!mounted || _welcomed) return;
        _welcomed = true;
        context.read<AudioService>().speak('Pick a world!');
      });
    });
  }

  @override
  Widget build(BuildContext context) {
    final bool calm = context.watch<SettingsService>().calmMode;
    final Color accent = AppColors.islandColor(AppConstants.gameWords, calm);
    final Color accentDeep = AppColors.deep(accent, calm);

    return Scaffold(
      backgroundColor: calm ? AppColors.calmCream : AppColors.cream,
      appBar: AppBar(
        title: Text(
          'Word Woods',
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
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
            child: IslandHeroBanner(
              islandId: AppConstants.gameWords,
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
                      'Pick a world!',
                      style: AppTextStyles.speechBubble,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
              itemCount: wordCategories.length,
              itemBuilder: (context, index) {
                final WordCategory category = wordCategories[index];
                return Padding(
                  padding: const EdgeInsets.only(bottom: 14),
                  child: _CategoryCard(
                    category: category,
                    calm: calm,
                    onTap: () {
                      context.read<AudioService>().playPop();
                      Navigator.of(context).push(
                        GentlePageRoute<void>(
                          page: _WordGridScreen(category: category),
                          calm: calm,
                        ),
                      );
                    },
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _CategoryCard extends StatelessWidget {
  const _CategoryCard({
    required this.category,
    required this.calm,
    required this.onTap,
  });

  final WordCategory category;
  final bool calm;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final Color color = AppColors.calmify(Color(category.colorValue), calm);
    final Color deep = AppColors.deep(color, calm);
    return PressableScale(
      onTap: onTap,
      semanticsLabel: category.title,
      child: Container(
        height: 104,
        padding: const EdgeInsets.symmetric(horizontal: 20),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.centerLeft,
            end: Alignment.centerRight,
            colors: [color, deep],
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
        child: Row(
          children: [
            _CategoryBadge(category: category),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    category.title,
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
                  Text(
                    '${category.words.length} words',
                    style: AppTextStyles.islandSubtitle,
                  ),
                ],
              ),
            ),
            const Icon(
              Icons.chevron_right_rounded,
              size: 36,
              color: Colors.white,
            ),
          ],
        ),
      ),
    );
  }
}

/// Category artwork: generated illustration where available, with
/// matching code-drawn badges for colours and numbers.
class _CategoryBadge extends StatelessWidget {
  const _CategoryBadge({required this.category});

  final WordCategory category;

  @override
  Widget build(BuildContext context) {
    final bool calm = context.watch<SettingsService>().calmMode;
    if (category.imageAsset != null) {
      return SoftIllustration(
        assetPath: category.imageAsset,
        fallbackEmoji: category.emoji,
        size: 76,
        borderRadius: 24,
        semanticsLabel: category.title,
      );
    }
    return Container(
      width: 76,
      height: 76,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: AppColors.card(calm),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AppColors.card(calm), width: 3),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.10),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: category.id == 'colors'
          ? const Wrap(
              spacing: 5,
              runSpacing: 5,
              alignment: WrapAlignment.center,
              children: [
                _MiniColorDot(Color(0xFFE53935)),
                _MiniColorDot(Color(0xFFFDD835)),
                _MiniColorDot(Color(0xFF1E88E5)),
                _MiniColorDot(Color(0xFF43A047)),
              ],
            )
          : Text(
              '123',
              style: TextStyle(
                fontSize: 30,
                fontWeight: FontWeight.w900,
                color:
                    Color.lerp(
                      Color(category.colorValue),
                      Colors.black,
                      0.18,
                    ) ??
                    Color(category.colorValue),
              ),
            ),
    );
  }
}

class _MiniColorDot extends StatelessWidget {
  const _MiniColorDot(this.color);

  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 24,
      height: 24,
      decoration: BoxDecoration(
        color: color,
        shape: BoxShape.circle,
        border: Border.all(color: Colors.white, width: 2),
      ),
    );
  }
}

/// One category's word grid, with a Listen & Find round mode.
class _WordGridScreen extends StatefulWidget {
  const _WordGridScreen({required this.category});

  final WordCategory category;

  @override
  State<_WordGridScreen> createState() => _WordGridScreenState();
}

class _WordGridScreenState extends State<_WordGridScreen> {
  static const int _totalRounds = 5;

  bool _finding = false;
  MascotExpression _finn = MascotExpression.happy;
  String _prompt = 'Tap a word!';
  final Set<String> _visited = <String>{};
  bool _allFoundAwarded = false;

  // Listen & Find round state.
  Word? _target;
  List<Word> _options = const [];
  int _round = 0;
  int _roundStars = 0;
  int _hintCount = 0;
  bool _acceptingInput = true;
  bool _celebrating = false;
  String _praise = '';
  final List<String> _celebrationStickers = [];
  Timer? _revertTimer;
  AudioService? _audioService;

  Color get _categoryColor => Color(widget.category.colorValue);

  AudioService get _audio => context.read<AudioService>();
  ProgressService get _progress => context.read<ProgressService>();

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

  void _setFinn(MascotExpression expression, {int revertAfterMs = 0}) {
    _revertTimer?.cancel();
    setState(() => _finn = expression);
    if (revertAfterMs > 0) {
      _revertTimer = Timer(Duration(milliseconds: revertAfterMs), () {
        if (mounted) setState(() => _finn = MascotExpression.happy);
      });
    }
  }

  void _onWordTap(Word word) {
    final bool firstVisit = _visited.add(word.id);
    setState(() {
      _finn = MascotExpression.happy;
      _prompt = '${word.text}!';
    });
    _audio.speak(word.text);
    if (firstVisit &&
        !_allFoundAwarded &&
        _visited.length >= widget.category.words.length) {
      _allFoundAwarded = true;
      _awardAllFoundBonus();
    }
  }

  Future<void> _awardAllFoundBonus() async {
    final List<String> unlocked = await _progress.addStars(
      AppConstants.gameWords,
    );
    if (!mounted) return;
    _celebrationStickers
      ..clear()
      ..addAll(unlocked);
    final bool calm = context.read<SettingsService>().calmMode;
    if (unlocked.isNotEmpty) {
      Future<void>.delayed(gentleDuration(620, calm), () {
        if (mounted) _audio.playStickerUnlock();
      });
    }
    setState(() {
      _celebrating = true;
      _praise = 'You found them all!';
      _finn = MascotExpression.cheer;
    });
    _audio.playStar();
    Future<void>.delayed(gentleDuration(900, calm), () {
      if (mounted) _audio.speakPraise('You found them all!');
    });
    Future<void>.delayed(gentleDuration(1700, calm), () {
      if (mounted) {
        setState(() {
          _celebrating = false;
          _celebrationStickers.clear();
          _finn = MascotExpression.happy;
        });
      }
    });
  }

  void _toggleFinding() {
    _audio.playPop();
    if (_finding) {
      setState(() {
        _finding = false;
        _celebrating = false;
        _acceptingInput = true;
        _finn = MascotExpression.happy;
        _prompt = 'Tap a word!';
      });
      return;
    }
    setState(() {
      _finding = true;
      _roundStars = 0;
      _round = 0;
      _celebrationStickers.clear();
    });
    _startFindRound();
  }

  void _startFindRound() {
    final List<Word> pool = List<Word>.of(widget.category.words)..shuffle();
    final Word target = pool.firstWhere(
      (word) => word != _target,
      orElse: () => pool.first,
    );
    final List<Word> options = <Word>[
      target,
      ...pool.where((word) => word != target).take(3),
    ]..shuffle();
    setState(() {
      _target = target;
      _options = options;
      _round += 1;
      _finn = MascotExpression.curious;
      _prompt = 'Find the ${target.text}!';
      _acceptingInput = true;
    });
    _audio.speak('Find the ${target.text}!');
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
        AppConstants.gameWords,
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
          ],
        ),
        actionsAlignment: MainAxisAlignment.center,
        actions: [
          PressableScale(
            child: TextButton(
              onPressed: () {
                Navigator.of(context).pop();
                _toggleFinding();
              },
              child: const Text('Explore', style: AppTextStyles.body),
            ),
          ),
          PressableScale(
            child: FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.deep(
                  AppColors.calmify(_categoryColor, calm),
                  calm,
                ),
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
    final bool calm = context.watch<SettingsService>().calmMode;

    return Scaffold(
      backgroundColor: calm ? AppColors.calmCream : AppColors.cream,
      appBar: AppBar(
        title: Text(
          widget.category.title,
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
        backgroundColor: AppColors.deep(
          AppColors.calmify(_categoryColor, calm),
          calm,
        ),
        foregroundColor: Colors.white,
        elevation: 0,
        centerTitle: true,
      ),
      body: Stack(
        children: [
          Column(
            children: [
              _buildFinnRow(calm),
              const SizedBox(height: 10),
              if (_finding) ...[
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
                        color: AppColors.deep(
                          AppColors.calmify(_categoryColor, calm),
                          calm,
                        ),
                        onPressed: _replayPrompt,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
              ],
              Expanded(
                child: _finding ? _buildFindGrid() : _buildExploreGrid(),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 14,
                ),
                child: BigButton(
                  label: _finding ? 'Back to exploring' : 'Listen & Find',
                  icon: _finding
                      ? Icons.grid_view_rounded
                      : Icons.volume_up_rounded,
                  color: AppColors.deep(
                    AppColors.calmify(_categoryColor, calm),
                    calm,
                  ),
                  onPressed: _toggleFinding,
                ),
              ),
            ],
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

  Widget _buildExploreGrid() {
    return GridView.builder(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 0),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        mainAxisSpacing: 14,
        crossAxisSpacing: 14,
        mainAxisExtent: 186,
      ),
      itemCount: widget.category.words.length,
      itemBuilder: (context, index) {
        final Word word = widget.category.words[index];
        return WordTile(
          word: word,
          categoryId: widget.category.id,
          color: AppColors.calmify(
            _categoryColor,
            context.watch<SettingsService>().calmMode,
          ),
          visited: _visited.contains(word.id),
          onTap: () => _onWordTap(word),
        );
      },
    );
  }

  Widget _buildFindGrid() {
    return GridView.builder(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 0),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        mainAxisSpacing: 14,
        crossAxisSpacing: 14,
        mainAxisExtent: 186,
      ),
      itemCount: _options.length,
      itemBuilder: (context, index) {
        final Word word = _options[index];
        final bool isTarget = word == _target;
        return WordTile(
          word: word,
          categoryId: widget.category.id,
          color: AppColors.calmify(
            _categoryColor,
            context.watch<SettingsService>().calmMode,
          ),
          wiggleKey: isTarget ? _hintCount : 0,
          onTap: () => _onOptionTap(word),
        );
      },
    );
  }
}
