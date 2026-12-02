import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../data/color_shapes_data.dart';
import '../services/audio/audio_service.dart';
import '../services/progress/progress_service.dart';
import '../services/progress/settings_service.dart';
import '../utils/app_colors.dart';
import '../utils/app_text_styles.dart';
import '../utils/constants.dart';
import '../widgets/big_button.dart';
import '../widgets/game_bits.dart';
import '../widgets/mascot_widget.dart';
import '../widgets/page_transitions.dart';
import '../widgets/pressable_scale.dart';
import '../widgets/world_decor.dart';

/// Color Cove — Discovery & Color/Shape Play (Step 2c).
///
/// A lively cove scene with two modes, both spoken and icon-driven
/// (no reading required):
/// - **Explore:** tap the eight colour blobs and six shapes. Each tap
///   speaks its English name and pops with a fun bounce. Finding
///   every colour (or every shape) earns a bonus star.
/// - **Find it!:** Finn asks for a colour or shape by voice ("Find
///   the Red!") and the child taps the matching object from 2–4 big
///   choices (ramping gently, like Listening Lake). A star per
///   correct find; gentle encouragement and a wiggle hint on a miss.
///   Five rounds per game.
class ColorCoveScreen extends StatefulWidget {
  const ColorCoveScreen({super.key});

  @override
  State<ColorCoveScreen> createState() => _ColorCoveScreenState();
}

class _ColorCoveScreenState extends State<ColorCoveScreen> {
  static const int _totalRounds = 5;

  bool _finding = false;
  MascotExpression _finn = MascotExpression.happy;
  String _prompt = 'Tap a color or a shape!';
  final Set<String> _visitedColors = <String>{};
  final Set<String> _visitedShapes = <String>{};
  bool _colorsBonusAwarded = false;
  bool _shapesBonusAwarded = false;

  // Find-it round state.
  _CoveItem? _target;
  List<_CoveItem> _options = const [];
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

  /// Gentle difficulty ramp: 2 choices at first, then 3, then 4.
  static int _optionCountForRound(int round) {
    if (round <= 2) return 2;
    if (round <= 4) return 3;
    return 4;
  }

  /// Find rounds alternate between colours (odd rounds) and shapes
  /// (even rounds) so the child practices both.
  static bool _roundIsColor(int round) => round.isOdd;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      Future<void>.delayed(const Duration(milliseconds: 600), () {
        if (!mounted || _welcomed) return;
        _welcomed = true;
        _audio.speak("Let's discover colors and shapes!");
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

  // --- Explore mode -------------------------------------------------

  void _onExploreTap(_CoveItem item) {
    final bool isColor = item.shapeKind == null;
    final Set<String> visited = isColor ? _visitedColors : _visitedShapes;
    final bool firstVisit = visited.add(item.id);
    setState(() {
      _finn = MascotExpression.happy;
      _prompt = '${item.name}!';
    });
    _audio.speak(item.name);
    if (!firstVisit) return;
    final List<_CoveItem> section = isColor
        ? _CoveItem.colors
        : _CoveItem.shapes;
    final bool sectionComplete = visited.length >= section.length;
    final bool bonusAwarded = isColor
        ? _colorsBonusAwarded
        : _shapesBonusAwarded;
    if (sectionComplete && !bonusAwarded) {
      if (isColor) {
        _colorsBonusAwarded = true;
      } else {
        _shapesBonusAwarded = true;
      }
      _awardSectionBonus(isColor ? 'colors' : 'shapes');
    }
  }

  Future<void> _awardSectionBonus(String section) async {
    final List<String> unlocked = await _progress.addStars(
      AppConstants.gameDiscovery,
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
      _praise = 'You found all the $section!';
      _finn = MascotExpression.cheer;
    });
    _audio.playStar();
    Future<void>.delayed(gentleDuration(900, calm), () {
      if (mounted) _audio.speakPraise('You found all the $section!');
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

  // --- Find-it mode -------------------------------------------------

  void _toggleFinding() {
    _audio.playPop();
    if (_finding) {
      setState(() {
        _finding = false;
        _celebrating = false;
        _acceptingInput = true;
        _finn = MascotExpression.happy;
        _prompt = 'Tap a color or a shape!';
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
    final int round = _round + 1;
    final bool isColor = _roundIsColor(round);
    final List<_CoveItem> pool = List<_CoveItem>.of(
      isColor ? _CoveItem.colors : _CoveItem.shapes,
    )..shuffle();
    final _CoveItem target = pool.firstWhere(
      (item) => item != _target,
      orElse: () => pool.first,
    );
    final int optionCount = _optionCountForRound(round);
    final List<_CoveItem> options = <_CoveItem>[
      target,
      ...pool.where((item) => item != target).take(optionCount - 1),
    ]..shuffle();
    setState(() {
      _target = target;
      _options = options;
      _round = round;
      _finn = MascotExpression.curious;
      _prompt = 'Find the ${target.name}!';
      _acceptingInput = true;
    });
    _audio.speak('Find the ${target.name}!');
  }

  void _replayPrompt() {
    final _CoveItem? target = _target;
    if (target == null) return;
    _audio.speak('Find the ${target.name}!');
  }

  Future<void> _onOptionTap(_CoveItem item) async {
    if (!_acceptingInput || _target == null) return;
    if (item == _target) {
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
        AppConstants.gameDiscovery,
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
    final Color accent = AppColors.islandColor(
      AppConstants.gameDiscovery,
      calm,
    );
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
              'You found $_roundStars out of $_totalRounds!',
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
    final bool calm = context.watch<SettingsService>().calmMode;
    final Color accent = AppColors.islandColor(
      AppConstants.gameDiscovery,
      calm,
    );
    final Color accentDeep = AppColors.deep(accent, calm);

    return Scaffold(
      backgroundColor: calm ? AppColors.calmCream : AppColors.cream,
      appBar: AppBar(
        title: Text(
          'Color Cove',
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
          // Gentle bubbles rising along the bottom edge (non-interactive).
          // They drift almost imperceptibly, and stay still in calm
          // mode.
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            height: 110,
            child: IgnorePointer(
              child: AmbientDrift(
                calm: calm,
                child: _CoveBubbles(calm: calm),
              ),
            ),
          ),
          Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
                child: IslandHeroBanner(
                  islandId: AppConstants.gameDiscovery,
                  baseColor: accent,
                ),
              ),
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
                        color: accentDeep,
                        onPressed: _replayPrompt,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
              ],
              Expanded(child: _finding ? _buildFindGrid() : _buildExplore()),
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 14,
                ),
                child: BigButton(
                  label: _finding ? 'Back to exploring' : 'Find it!',
                  icon: _finding
                      ? Icons.grid_view_rounded
                      : Icons.volume_up_rounded,
                  color: accentDeep,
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

  Widget _buildExplore() {
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 0),
      children: [
        _sectionHeader('Colors'),
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 4,
            mainAxisSpacing: 12,
            crossAxisSpacing: 12,
            // Fixed tile height (not an aspect ratio): the tile content
            // is ~108px tall, so a width-derived height (~87px on a
            // phone) overflowed and the visited star — the last child
            // of the tile's Column — was painted below the tile edge
            // where the next row's card covered it. A fixed height
            // keeps the star visible on every screen width.
            mainAxisExtent: 132,
          ),
          itemCount: _CoveItem.colors.length,
          itemBuilder: (context, index) {
            final _CoveItem item = _CoveItem.colors[index];
            return _CoveTile(
              item: item,
              visited: _visitedColors.contains(item.id),
              onTap: () => _onExploreTap(item),
            );
          },
        ),
        const SizedBox(height: 18),
        _sectionHeader('Shapes'),
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 3,
            mainAxisSpacing: 12,
            crossAxisSpacing: 12,
            // Same fixed height as the Colors grid (see the note
            // there): an aspect ratio made the tiles too short for
            // their content on narrow phones, hiding the visited star.
            mainAxisExtent: 132,
          ),
          itemCount: _CoveItem.shapes.length,
          itemBuilder: (context, index) {
            final _CoveItem item = _CoveItem.shapes[index];
            return _CoveTile(
              item: item,
              visited: _visitedShapes.contains(item.id),
              onTap: () => _onExploreTap(item),
            );
          },
        ),
        const SizedBox(height: 12),
      ],
    );
  }

  Widget _sectionHeader(String title) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10, top: 4),
      child: Text(title, style: AppTextStyles.heading),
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
        final _CoveItem item = _options[index];
        final bool isTarget = item == _target;
        return _CoveTile(
          item: item,
          big: true,
          wiggleKey: isTarget ? _hintCount : 0,
          onTap: () => _onOptionTap(item),
        );
      },
    );
  }
}

/// One discoverable thing in the cove: either a colour swatch
/// ([shapeKind] is null) or a shape drawn in [color].
class _CoveItem {
  const _CoveItem._({
    required this.id,
    required this.name,
    required this.color,
    this.shapeKind,
  });

  factory _CoveItem.color(CoveColor coveColor) => _CoveItem._(
    id: coveColor.id,
    name: coveColor.name,
    color: Color(coveColor.colorValue),
  );

  factory _CoveItem.shape(CoveShape coveShape) => _CoveItem._(
    id: coveShape.id,
    name: coveShape.name,
    color: Color(coveShape.colorValue),
    shapeKind: coveShape.kind,
  );

  static final List<_CoveItem> colors = coveColors
      .map(_CoveItem.color)
      .toList();
  static final List<_CoveItem> shapes = coveShapes
      .map(_CoveItem.shape)
      .toList();

  final String id;
  final String name;
  final Color color;
  final CoveShapeKind? shapeKind;
}

/// One big tappable cove tile (colour blob or shape).
///
/// Tapping uses the shared tactile spring. [wiggleKey] >
/// 0 makes the tile do a gentle hint wiggle (right answer after a
/// miss). Visited tiles in explore mode show a small gold star.
class _CoveTile extends StatelessWidget {
  const _CoveTile({
    required this.item,
    required this.onTap,
    this.visited = false,
    this.big = false,
    this.wiggleKey = 0,
  });

  final _CoveItem item;
  final VoidCallback onTap;
  final bool visited;
  final bool big;
  final int wiggleKey;

  Widget _illustration(bool calm) {
    final double size = big ? 76 : 56;
    if (item.shapeKind != null) {
      return _ShapeIcon(kind: item.shapeKind!, color: item.color, size: size);
    }
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: item.color,
        shape: BoxShape.circle,
        border: Border.all(color: AppColors.card(calm), width: 4),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.14),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Stack(
        children: [
          Positioned(
            left: size * 0.18,
            top: size * 0.14,
            child: Container(
              width: size * 0.28,
              height: size * 0.17,
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.42),
                borderRadius: BorderRadius.circular(999),
              ),
            ),
          ),
          Positioned.fill(
            child: Container(
              margin: const EdgeInsets.all(7),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: AppColors.ink.withValues(alpha: 0.10),
                  width: 2,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final bool calm = context.watch<SettingsService>().calmMode;
    final Widget card = Container(
      width: double.infinity,
      height: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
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
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            height: big ? 76 : 56,
            child: Center(child: _illustration(calm)),
          ),
          const SizedBox(height: 6),
          SizedBox(
            height: 28,
            child: Center(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.center,
                child: Text(
                  item.name,
                  style: AppTextStyles.body.copyWith(height: 1.0),
                  textAlign: TextAlign.center,
                  maxLines: 1,
                ),
              ),
            ),
          ),
          const SizedBox(height: 2),
          SizedBox(
            height: 22,
            child: Center(
              child: visited
                  ? Icon(
                      Icons.star_rounded,
                      size: 18,
                      color: AppColors.star(calm),
                    )
                  : const SizedBox(width: 18, height: 18),
            ),
          ),
        ],
      ),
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
      semanticsLabel: item.name,
      child: wiggled,
    );
  }
}

/// A shape drawn in code (no image asset): circle, square, triangle,
/// star, heart, or rectangle, in the given [color].
class _ShapeIcon extends StatelessWidget {
  const _ShapeIcon({required this.kind, required this.color, this.size = 64});

  final CoveShapeKind kind;
  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: _ShapePainter(kind: kind, color: color),
      ),
    );
  }
}

class _ShapePainter extends CustomPainter {
  const _ShapePainter({required this.kind, required this.color});

  final CoveShapeKind kind;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final Path path = _shapePath(size);
    // Soft offset shadow, saturated fill, warm outline and a small
    // glossy highlight make the code-drawn shapes feel like part of
    // the same sticker family as the generated illustrations.
    canvas.save();
    canvas.translate(0, 4);
    canvas.drawPath(
      path,
      Paint()..color = Colors.black.withValues(alpha: 0.13),
    );
    canvas.restore();

    canvas.drawPath(path, Paint()..color = color);
    canvas.drawPath(
      path,
      Paint()
        ..color = AppColors.ink.withValues(alpha: 0.16)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3
        ..strokeJoin = StrokeJoin.round,
    );

    canvas.save();
    canvas.clipPath(path);
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(size.width * 0.34, size.height * 0.27),
        width: size.width * 0.30,
        height: size.height * 0.16,
      ),
      Paint()..color = Colors.white.withValues(alpha: 0.34),
    );
    canvas.restore();
  }

  Path _shapePath(Size size) {
    final double w = size.width;
    final double h = size.height;
    final Offset center = Offset(w / 2, h / 2);
    switch (kind) {
      case CoveShapeKind.circle:
        return Path()..addOval(
          Rect.fromCircle(center: center, radius: math.min(w, h) * 0.44),
        );
      case CoveShapeKind.square:
        return Path()..addRRect(
          RRect.fromRectAndRadius(
            Rect.fromCenter(center: center, width: w * 0.82, height: h * 0.82),
            const Radius.circular(14),
          ),
        );
      case CoveShapeKind.triangle:
        return Path()
          ..moveTo(w * 0.50, h * 0.10)
          ..quadraticBezierTo(w * 0.55, h * 0.10, w * 0.60, h * 0.18)
          ..lineTo(w * 0.88, h * 0.78)
          ..quadraticBezierTo(w * 0.93, h * 0.90, w * 0.80, h * 0.90)
          ..lineTo(w * 0.20, h * 0.90)
          ..quadraticBezierTo(w * 0.07, h * 0.90, w * 0.12, h * 0.78)
          ..lineTo(w * 0.40, h * 0.18)
          ..quadraticBezierTo(w * 0.45, h * 0.10, w * 0.50, h * 0.10)
          ..close();
      case CoveShapeKind.star:
        return _starPath(center, math.min(w, h) * 0.46);
      case CoveShapeKind.heart:
        return Path()
          ..moveTo(w / 2, h * 0.90)
          ..cubicTo(w * 0.03, h * 0.56, w * 0.07, h * 0.07, w / 2, h * 0.32)
          ..cubicTo(w * 0.93, h * 0.07, w * 0.97, h * 0.56, w / 2, h * 0.90)
          ..close();
      case CoveShapeKind.rectangle:
        return Path()..addRRect(
          RRect.fromRectAndRadius(
            Rect.fromCenter(center: center, width: w * 0.92, height: h * 0.58),
            const Radius.circular(14),
          ),
        );
    }
  }

  /// A soft five-pointed star centred on [center] with outer radius [r].
  Path _starPath(Offset center, double r) {
    final double inner = r * 0.52;
    final Path path = Path();
    for (int i = 0; i < 10; i++) {
      final double radius = i.isEven ? r : inner;
      final double angle = -math.pi / 2 + i * math.pi / 5;
      final Offset point = Offset(
        center.dx + math.cos(angle) * radius,
        center.dy + math.sin(angle) * radius,
      );
      if (i == 0) {
        path.moveTo(point.dx, point.dy);
      } else {
        path.lineTo(point.dx, point.dy);
      }
    }
    path.close();
    return path;
  }

  @override
  bool shouldRepaint(covariant _ShapePainter oldDelegate) =>
      oldDelegate.kind != kind || oldDelegate.color != color;
}

/// Rising bubbles along the bottom of the Color Cove screen — a
/// playful cove accent that never gets in the way of the tiles.
class _CoveBubbles extends StatelessWidget {
  const _CoveBubbles({required this.calm});

  final bool calm;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: _CoveBubblesPainter(calm: calm),
      child: const SizedBox.expand(),
    );
  }
}

class _CoveBubblesPainter extends CustomPainter {
  const _CoveBubblesPainter({required this.calm});

  final bool calm;

  @override
  void paint(Canvas canvas, Size size) {
    final Color bubbleColor = (calm ? AppColors.coveCalm : AppColors.cove)
        .withValues(alpha: 0.30);
    final Paint stroke = Paint()
      ..color = bubbleColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3;
    final Paint fill = Paint()
      ..color = bubbleColor.withValues(alpha: 0.5)
      ..style = PaintingStyle.fill;
    for (final (Offset center, double radius, bool filled)
        in <(Offset, double, bool)>[
          (Offset(size.width * 0.12, size.height * 0.62), 10, false),
          (Offset(size.width * 0.30, size.height * 0.38), 7, true),
          (Offset(size.width * 0.52, size.height * 0.70), 12, false),
          (Offset(size.width * 0.72, size.height * 0.42), 8, true),
          (Offset(size.width * 0.88, size.height * 0.66), 10, false),
        ]) {
      canvas.drawCircle(center, radius, filled ? fill : stroke);
    }
    // One soft wave line across the very bottom.
    final Path wave = Path()..moveTo(-4, size.height * 0.92);
    for (double x = 0; x <= size.width + 4; x += 8) {
      wave.lineTo(
        x,
        size.height * 0.92 + math.sin((x / size.width) * math.pi * 2) * 4,
      );
    }
    canvas.drawPath(
      wave,
      Paint()
        ..color = bubbleColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4
        ..strokeCap = StrokeCap.round,
    );
  }

  @override
  bool shouldRepaint(covariant _CoveBubblesPainter oldDelegate) =>
      oldDelegate.calm != calm;
}
