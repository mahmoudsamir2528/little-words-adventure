import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../data/categories_data.dart';
import '../data/stickers_data.dart';
import '../models/word.dart';
import '../services/audio/audio_service.dart';
import '../services/progress/progress_service.dart';
import '../services/progress/settings_service.dart';
import '../utils/app_colors.dart';
import '../utils/app_text_styles.dart';
import '../utils/constants.dart';
import '../widgets/big_button.dart';
import '../widgets/game_bits.dart';
import '../widgets/mascot_widget.dart';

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
    final Color accentDeep = Color.lerp(accent, Colors.black, 0.18) ?? accent;

    return Scaffold(
      backgroundColor: calm ? AppColors.calmCream : AppColors.cream,
      appBar: AppBar(
        title: Text(
          'Word Woods',
          style: AppTextStyles.heading.copyWith(
            color: Colors.white,
            shadows: const [
              Shadow(
                  color: Color(0x40000000), blurRadius: 3, offset: Offset(0, 1))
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
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 0),
            child: Row(
              children: [
                const MascotWidget(
                    expression: MascotExpression.happy, size: 96),
                const SizedBox(width: 14),
                Expanded(
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 18, vertical: 14),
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
                        MaterialPageRoute<void>(
                          builder: (_) =>
                              _WordGridScreen(category: category),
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

class _CategoryCard extends StatefulWidget {
  const _CategoryCard({
    required this.category,
    required this.calm,
    required this.onTap,
  });

  final WordCategory category;
  final bool calm;
  final VoidCallback onTap;

  @override
  State<_CategoryCard> createState() => _CategoryCardState();
}

class _CategoryCardState extends State<_CategoryCard> {
  double _scale = 1.0;

  @override
  Widget build(BuildContext context) {
    final Color color = Color(widget.category.colorValue);
    final Color deep = Color.lerp(color, Colors.black, 0.16) ?? color;
    return GestureDetector(
      onTapDown: (_) => setState(() => _scale = 0.96),
      onTapUp: (_) => setState(() => _scale = 1.0),
      onTapCancel: () => setState(() => _scale = 1.0),
      onTap: widget.onTap,
      child: AnimatedScale(
        scale: _scale,
        duration: const Duration(milliseconds: 120),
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
              Text(widget.category.emoji,
                  style: const TextStyle(fontSize: 52)),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      widget.category.title,
                      style: AppTextStyles.heading.copyWith(
                        color: Colors.white,
                        shadows: const [
                          Shadow(
                              color: Color(0x40000000),
                              blurRadius: 3,
                              offset: Offset(0, 1))
                        ],
                      ),
                    ),
                    Text(
                      '${widget.category.words.length} words',
                      style: AppTextStyles.islandSubtitle,
                    ),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right_rounded,
                  size: 36, color: Colors.white),
            ],
          ),
        ),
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
  final List<String> _newStickers = [];
  Timer? _revertTimer;

  Color get _categoryColor => Color(widget.category.colorValue);
  Color get _categoryDeep =>
      Color.lerp(_categoryColor, Colors.black, 0.25) ?? _categoryColor;

  AudioService get _audio => context.read<AudioService>();
  ProgressService get _progress => context.read<ProgressService>();

  @override
  void dispose() {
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
    if (firstVisit && !_allFoundAwarded && _visited.length >= widget.category.words.length) {
      _allFoundAwarded = true;
      _awardAllFoundBonus();
    }
  }

  Future<void> _awardAllFoundBonus() async {
    final List<String> unlocked =
        await _progress.addStars(AppConstants.gameWords);
    if (!mounted) return;
    _newStickers.addAll(unlocked);
    setState(() {
      _celebrating = true;
      _praise = 'You found them all!';
      _finn = MascotExpression.cheer;
    });
    _audio.playStar();
    Future<void>.delayed(const Duration(milliseconds: 900), () {
      if (mounted) _audio.speak('You found them all!');
    });
    Future<void>.delayed(const Duration(milliseconds: 1700), () {
      if (mounted) {
        setState(() {
          _celebrating = false;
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
      _newStickers.clear();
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
      setState(() {
        _acceptingInput = false;
        _roundStars += 1;
        _celebrating = true;
        _praise = AppConstants.praisePhrases[
            math.Random().nextInt(AppConstants.praisePhrases.length)];
        _finn = MascotExpression.cheer;
      });
      _audio.playStar();
      final List<String> unlocked =
          await _progress.addStars(AppConstants.gameWords);
      if (!mounted) return;
      _newStickers.addAll(unlocked);
      Future<void>.delayed(const Duration(milliseconds: 900), () {
        if (mounted) _audio.speak(_praise);
      });
      Future<void>.delayed(const Duration(milliseconds: 1700), () {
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
    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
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
            ),
            const SizedBox(height: 16),
            const Text('You did it!',
                style: AppTextStyles.heading, textAlign: TextAlign.center),
            const SizedBox(height: 8),
            Text(
              'You found $_roundStars out of $_totalRounds words!$stickerLine',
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
              _toggleFinding();
            },
            child: const Text('Explore', style: AppTextStyles.body),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: _categoryDeep,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(24),
              ),
              padding:
                  const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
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

    return Scaffold(
      backgroundColor: calm ? AppColors.calmCream : AppColors.cream,
      appBar: AppBar(
        title: Text(
          widget.category.title,
          style: AppTextStyles.heading.copyWith(
            color: Colors.white,
            shadows: const [
              Shadow(
                  color: Color(0x40000000), blurRadius: 3, offset: Offset(0, 1))
            ],
          ),
        ),
        backgroundColor:
            calm ? Color.lerp(_categoryColor, Colors.black, 0.10) : _categoryDeep,
        foregroundColor: Colors.white,
        elevation: 0,
        centerTitle: true,
      ),
      body: Stack(
        children: [
          Column(
            children: [
              _buildFinnRow(),
              const SizedBox(height: 10),
              if (_finding) ...[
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
                        color: _categoryDeep,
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
                padding:
                    const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
                child: BigButton(
                  label: _finding ? 'Back to exploring' : 'Listen & Find',
                  icon: _finding
                      ? Icons.grid_view_rounded
                      : Icons.volume_up_rounded,
                  color: _categoryDeep,
                  onPressed: _toggleFinding,
                ),
              ),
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
              padding:
                  const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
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

  Widget _buildExploreGrid() {
    return GridView.builder(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 0),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        mainAxisSpacing: 14,
        crossAxisSpacing: 14,
        childAspectRatio: 0.98,
      ),
      itemCount: widget.category.words.length,
      itemBuilder: (context, index) {
        final Word word = widget.category.words[index];
        return _WordTile(
          word: word,
          categoryId: widget.category.id,
          color: _categoryColor,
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
        childAspectRatio: 0.98,
      ),
      itemCount: _options.length,
      itemBuilder: (context, index) {
        final Word word = _options[index];
        final bool isTarget = word == _target;
        return _WordTile(
          word: word,
          categoryId: widget.category.id,
          color: _categoryColor,
          wiggleKey: isTarget ? _hintCount : 0,
          onTap: () => _onOptionTap(word),
        );
      },
    );
  }
}

/// Real colours for the colour words, so the child sees the actual
/// colour instead of a coloured-dot emoji.
const Map<String, Color> _colorSwatches = <String, Color>{
  'Red': Color(0xFFE53935),
  'Blue': Color(0xFF1E88E5),
  'Yellow': Color(0xFFFDD835),
  'Green': Color(0xFF43A047),
  'Orange': Color(0xFFFB8C00),
  'Purple': Color(0xFF8E24AA),
  'Pink': Color(0xFFEC407A),
  'Brown': Color(0xFF8D6E63),
};

/// One big tappable word card.
///
/// The illustration depends on the category: a big numeral for
/// numbers, a real colour circle for colours, a big emoji otherwise.
/// [wiggleKey] > 0 makes the card do a gentle hint wiggle.
class _WordTile extends StatefulWidget {
  const _WordTile({
    required this.word,
    required this.categoryId,
    required this.color,
    required this.onTap,
    this.visited = false,
    this.wiggleKey = 0,
  });

  final Word word;
  final String categoryId;
  final Color color;
  final VoidCallback onTap;
  final bool visited;
  final int wiggleKey;

  @override
  State<_WordTile> createState() => _WordTileState();
}

class _WordTileState extends State<_WordTile> {
  double _scale = 1.0;

  Widget _illustration() {
    if (widget.categoryId == 'numbers') {
      final String digit = widget.word.id.split('_').last;
      return Text(
        digit,
        style: TextStyle(
          fontSize: 68,
          fontWeight: FontWeight.w900,
          color: Color.lerp(widget.color, Colors.black, 0.2) ?? widget.color,
          height: 1.0,
        ),
      );
    }
    if (widget.categoryId == 'colors') {
      final Color swatch =
          _colorSwatches[widget.word.text] ?? widget.color;
      return Container(
        width: 68,
        height: 68,
        decoration: BoxDecoration(
          color: swatch,
          shape: BoxShape.circle,
          border: Border.all(color: Colors.black.withValues(alpha: 0.12),
              width: 3),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.12),
              blurRadius: 8,
              offset: const Offset(0, 3),
            ),
          ],
        ),
      );
    }
    return Text(widget.word.emoji, style: const TextStyle(fontSize: 60));
  }

  @override
  Widget build(BuildContext context) {
    final Widget card = Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(28),
        border: widget.visited
            ? Border.all(
                color: widget.color.withValues(alpha: 0.7), width: 3)
            : null,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.10),
            blurRadius: 12,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          _illustration(),
          const SizedBox(height: 10),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8),
            child: Text(
              widget.word.text,
              style: AppTextStyles.body,
              textAlign: TextAlign.center,
            ),
          ),
          if (widget.visited)
            const Padding(
              padding: EdgeInsets.only(top: 4),
              child: Icon(Icons.check_circle_rounded,
                  size: 20, color: Color(0xFF58B368)),
            ),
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
