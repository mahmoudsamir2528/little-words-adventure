import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../services/progress/settings_service.dart';
import '../utils/app_assets.dart';

import '../utils/app_colors.dart';

/// Code-drawn adventure-world accents for the home screen and island
/// cards. Everything is painted with [CustomPainter] — no image
/// assets — so the world stays cohesive, calm, and uncluttered.
///
/// - [HomeSkyDecor]: a soft sun with short rays and a few drifting
///   clouds, painted across the top of the home screen. The clouds
///   drift slowly (frozen in calm mode).
/// - [HomeHillsDecor]: two gentle grass hills along the bottom edge.
/// - [IslandScene]: a small rounded "window" on each island card with
///   its cohesive generated island badge (code-drawn scene fallback).
/// - [IslandHeroBanner]: the shared-element banner a game screen
///   shows at its top — it is the Hero partner of the island card's
///   scene, so the scene flies from the map into the game.
/// - [AmbientDrift]: a slow, gentle vertical float for decorative
///   bands (bubbles, waves). Still in calm mode.
class HomeSkyDecor extends StatefulWidget {
  const HomeSkyDecor({super.key, required this.calm});

  final bool calm;

  @override
  State<HomeSkyDecor> createState() => _HomeSkyDecorState();
}

class _HomeSkyDecorState extends State<HomeSkyDecor>
    with SingleTickerProviderStateMixin {
  late final AnimationController _driftController;

  @override
  void initState() {
    super.initState();
    _driftController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 36),
    );
    if (!widget.calm) _driftController.repeat();
  }

  @override
  void didUpdateWidget(covariant HomeSkyDecor oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.calm != oldWidget.calm) {
      if (widget.calm) {
        _driftController.stop();
      } else {
        _driftController.repeat();
      }
    }
  }

  @override
  void dispose() {
    _driftController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _driftController,
      builder: (context, child) {
        return CustomPaint(
          painter: _SkyPainter(
            calm: widget.calm,
            drift: widget.calm ? 0.0 : _driftController.value,
          ),
          child: const SizedBox.expand(),
        );
      },
    );
  }
}

class _SkyPainter extends CustomPainter {
  const _SkyPainter({required this.calm, this.drift = 0.0});

  final bool calm;

  /// 0.0–1.0 progress of the slow cloud drift; 0 in calm mode.
  final double drift;

  @override
  void paint(Canvas canvas, Size size) {
    final Color sunColor = calm ? AppColors.calmSunny : AppColors.sunny;
    final Color cloudColor = AppColors.card(calm)
        .withValues(alpha: calm ? 0.52 : 0.85);

    // Sun: soft disc with short rounded rays, top-right.
    final Offset sunCenter = Offset(size.width * 0.86, size.height * 0.075);
    final double sunRadius = size.width * 0.075;
    final Paint rayPaint = Paint()
      ..color = sunColor.withValues(alpha: calm ? 0.38 : 0.75)
      ..strokeWidth = sunRadius * 0.16
      ..strokeCap = StrokeCap.round;
    for (int i = 0; i < 8; i++) {
      final double angle = (i / 8) * math.pi * 2;
      final Offset from = Offset(
        sunCenter.dx + math.cos(angle) * sunRadius * 1.25,
        sunCenter.dy + math.sin(angle) * sunRadius * 1.25,
      );
      final Offset to = Offset(
        sunCenter.dx + math.cos(angle) * sunRadius * 1.55,
        sunCenter.dy + math.sin(angle) * sunRadius * 1.55,
      );
      canvas.drawLine(from, to, rayPaint);
    }
    canvas.drawCircle(sunCenter, sunRadius, Paint()..color = sunColor);
    canvas.drawCircle(
      sunCenter,
      sunRadius * 0.62,
      Paint()..color = Colors.white.withValues(alpha: 0.35),
    );

    // Clouds: overlapping soft blobs, kept high so they never crowd
    // the islands or buttons. Each cloud sways gently sideways as
    // [drift] advances (frozen at 0 in calm mode).
    _drawCloud(
      canvas,
      Offset(
        size.width * 0.16 + math.sin(drift * math.pi * 2) * size.width * 0.03,
        size.height * 0.10,
      ),
      size.width * 0.085,
      cloudColor,
    );
    _drawCloud(
      canvas,
      Offset(
        size.width * 0.48 +
            math.sin((drift + 0.33) * math.pi * 2) * size.width * 0.02,
        size.height * 0.055,
      ),
      size.width * 0.06,
      cloudColor,
    );
    _drawCloud(
      canvas,
      Offset(
        size.width * 0.62 +
            math.sin((drift + 0.66) * math.pi * 2) * size.width * 0.025,
        size.height * 0.16,
      ),
      size.width * 0.05,
      cloudColor.withValues(alpha: 0.7),
    );
  }

  void _drawCloud(Canvas canvas, Offset center, double radius, Color color) {
    final Paint paint = Paint()..color = color;
    canvas.drawCircle(center, radius, paint);
    canvas.drawCircle(
      Offset(center.dx - radius * 0.9, center.dy + radius * 0.25),
      radius * 0.7,
      paint,
    );
    canvas.drawCircle(
      Offset(center.dx + radius * 0.9, center.dy + radius * 0.25),
      radius * 0.75,
      paint,
    );
    canvas.drawCircle(
      Offset(center.dx - radius * 0.35, center.dy - radius * 0.45),
      radius * 0.65,
      paint,
    );
  }

  @override
  bool shouldRepaint(covariant _SkyPainter oldDelegate) =>
      oldDelegate.calm != calm || oldDelegate.drift != drift;
}

class HomeHillsDecor extends StatelessWidget {
  const HomeHillsDecor({super.key, required this.calm});

  final bool calm;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: _HillsPainter(calm: calm),
      child: const SizedBox.expand(),
    );
  }
}

class _HillsPainter extends CustomPainter {
  const _HillsPainter({required this.calm});

  final bool calm;

  @override
  void paint(Canvas canvas, Size size) {
    final Color backHill = (calm ? AppColors.calmMint : AppColors.mint)
        .withValues(alpha: calm ? 0.38 : 0.5);
    final Color frontHill = (calm ? AppColors.calmMint : AppColors.grass)
        .withValues(alpha: calm ? 0.42 : 0.55);

    // Back hill: a wide gentle arc rising from the left.
    final Path back = Path()
      ..moveTo(0, size.height)
      ..lineTo(0, size.height * 0.55)
      ..quadraticBezierTo(
        size.width * 0.35,
        -size.height * 0.25,
        size.width * 0.8,
        size.height * 0.5,
      )
      ..quadraticBezierTo(
        size.width * 0.92,
        size.height * 0.62,
        size.width,
        size.height * 0.55,
      )
      ..lineTo(size.width, size.height)
      ..close();
    canvas.drawPath(back, Paint()..color = backHill);

    // Front hill: a low arc rising from the right.
    final Path front = Path()
      ..moveTo(0, size.height)
      ..lineTo(0, size.height * 0.8)
      ..quadraticBezierTo(
        size.width * 0.3,
        size.height * 0.25,
        size.width * 0.65,
        size.height * 0.75,
      )
      ..quadraticBezierTo(
        size.width * 0.85,
        size.height * 0.95,
        size.width,
        size.height * 0.8,
      )
      ..lineTo(size.width, size.height)
      ..close();
    canvas.drawPath(front, Paint()..color = frontHill);

    // A few tiny flowers peeking out of the front hill.
    final Paint flowerPaint = Paint()
      ..color = AppColors.card(calm).withValues(alpha: calm ? 0.42 : 0.8);
    for (final Offset spot in <Offset>[
      Offset(size.width * 0.18, size.height * 0.78),
      Offset(size.width * 0.52, size.height * 0.86),
      Offset(size.width * 0.86, size.height * 0.82),
    ]) {
      canvas.drawCircle(spot, 3.5, flowerPaint);
    }
  }

  @override
  bool shouldRepaint(covariant _HillsPainter oldDelegate) =>
      oldDelegate.calm != calm;
}

/// A circular island icon with a bold, pre-reader semantic cue.
///
/// The generated island art supplies the cohesive world, but on its
/// own it was too detailed and ambiguous at card size. A large centred
/// foreground cue now carries the meaning without needing the label:
/// ABC letters for Letter Lagoon, a cat for Word Woods, an ear for
/// Listening Lake, and three bold shapes for Color Cove. The artwork
/// is cropped slightly larger inside the circle so tiny background
/// details do not compete with that cue.
class IslandScene extends StatelessWidget {
  const IslandScene({
    super.key,
    required this.islandId,
    required this.baseColor,
    this.height = 64,
  });

  final String islandId;
  final Color baseColor;

  /// Diameter of the circular icon. The widget itself may be wider
  /// (for example in a game hero banner); the circle stays centred.
  final double height;

  /// Generated island art, or null for islands drawn by the painter
  /// fallback (Numbers Island has no generated art yet).
  String? get _assetPath => AppAssets.islandImages[islandId];

  Widget _fallbackScene() {
    return Container(
      color: Color.lerp(baseColor, Colors.white, 0.35) ?? baseColor,
      child: CustomPaint(
        painter: _IslandScenePainter(
          islandId: islandId,
          deep: Color.lerp(baseColor, Colors.black, 0.22) ?? baseColor,
        ),
        child: const SizedBox.expand(),
      ),
    );
  }

  Widget _semanticCue(double size, bool calm) {
    switch (islandId) {
      case 'words':
        return _IslandCueBadge(
          size: size,
          calm: calm,
          child: ClipOval(
            child: Image.asset(
              'assets/images/words/cat.png',
              fit: BoxFit.cover,
              alignment: Alignment.center,
              errorBuilder: (context, error, stackTrace) => Center(
                child: Text(
                  '🐱',
                  style: TextStyle(fontSize: size * 0.34, height: 1.0),
                  textAlign: TextAlign.center,
                ),
              ),
            ),
          ),
        );
      case 'listen':
        return _IslandCueBadge(
          size: size,
          calm: calm,
          child: Center(
            child: Icon(
              Icons.hearing_rounded,
              size: size * 0.36,
              color: const Color(0xFF087F78),
            ),
          ),
        );
      case 'discovery':
        return SizedBox(
          width: size * 0.88,
          height: size * 0.42,
          child: CustomPaint(painter: const _BoldShapesPainter()),
        );
      case 'numbers':
        return _IslandCueBadge(
          size: size,
          calm: calm,
          child: Center(
            child: Text(
              '١٢٣',
              style: TextStyle(
                fontSize: size * 0.30,
                height: 1.0,
                fontWeight: FontWeight.w900,
                color: const Color(0xFFC2570B),
              ),
              textAlign: TextAlign.center,
            ),
          ),
        );
      case 'abc':
      default:
        return Container(
          width: size * 0.86,
          height: size * 0.36,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: AppColors.card(calm).withValues(alpha: 0.97),
            borderRadius: BorderRadius.circular(999),
            border: Border.all(color: AppColors.card(calm), width: 2),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.16),
                blurRadius: 6,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              _CueLetter(
                letter: 'A',
                color: const Color(0xFF1976D2),
                size: size,
              ),
              _CueLetter(
                letter: 'B',
                color: const Color(0xFFE53935),
                size: size,
              ),
              _CueLetter(
                letter: 'C',
                color: const Color(0xFF43A047),
                size: size,
              ),
            ],
          ),
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    bool calm = false;
    try {
      calm = context.watch<SettingsService>().calmMode;
    } on ProviderNotFoundException {
      calm = false;
    }
    return SizedBox(
      height: height,
      width: double.infinity,
      child: Center(
        child: SizedBox(
          width: height,
          height: height,
          child: Container(
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: AppColors.card(calm),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.14),
                  blurRadius: 9,
                  offset: const Offset(0, 3),
                ),
              ],
            ),
            child: ClipOval(
              child: Stack(
                alignment: Alignment.center,
                children: [
                  Positioned.fill(
                    child: Transform.scale(
                      scale: 1.14,
                      child: _assetPath == null
                          ? _fallbackScene()
                          : Image.asset(
                              _assetPath!,
                              fit: BoxFit.cover,
                              alignment: Alignment.center,
                              errorBuilder: (context, error, stackTrace) =>
                                  _fallbackScene(),
                            ),
                    ),
                  ),
                  if (calm)
                    Positioned.fill(
                      child: IgnorePointer(
                        child: ColoredBox(
                          color: AppColors.calmCream.withValues(alpha: 0.14),
                        ),
                      ),
                    ),
                  if (islandId == 'discovery')
                    Center(child: _semanticCue(height, calm))
                  else
                    Positioned(
                      left: 0,
                      right: 0,
                      bottom: height * 0.055,
                      child: Center(child: _semanticCue(height, calm)),
                    ),
                  Positioned.fill(
                    child: IgnorePointer(
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: AppColors.card(calm),
                            width: 3,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _CueLetter extends StatelessWidget {
  const _CueLetter({
    required this.letter,
    required this.color,
    required this.size,
  });

  final String letter;
  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size * 0.24,
      height: size * 0.30,
      child: Center(
        child: Text(
          letter,
          style: TextStyle(
            fontSize: size * 0.25,
            fontWeight: FontWeight.w900,
            color: color,
            height: 1.0,
          ),
          textAlign: TextAlign.center,
        ),
      ),
    );
  }
}

/// White circular badge used for the cat/ear foreground cues.
class _IslandCueBadge extends StatelessWidget {
  const _IslandCueBadge({
    required this.size,
    required this.calm,
    required this.child,
  });

  final double size;
  final bool calm;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final double diameter = size * 0.54;
    return Container(
      width: diameter,
      height: diameter,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: AppColors.card(calm).withValues(alpha: 0.98),
        shape: BoxShape.circle,
        border: Border.all(color: AppColors.card(calm), width: 3),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.16),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: ClipOval(
        child: SizedBox(width: diameter, height: diameter, child: child),
      ),
    );
  }
}

/// Three oversized, high-contrast shapes for Color Cove.
class _BoldShapesPainter extends CustomPainter {
  const _BoldShapesPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final double shape = size.height * 0.82;
    final double cy = size.height / 2;
    final List<Offset> centers = <Offset>[
      Offset(size.width * 0.18, cy),
      Offset(size.width * 0.50, cy),
      Offset(size.width * 0.82, cy),
    ];

    void outlined(Path path, Color color) {
      canvas.drawPath(
        path,
        Paint()
          ..color = Colors.white
          ..style = PaintingStyle.stroke
          ..strokeWidth = math.max(3.0, size.height * 0.10)
          ..strokeJoin = StrokeJoin.round,
      );
      canvas.drawPath(path, Paint()..color = color);
    }

    final Path circle = Path()
      ..addOval(Rect.fromCircle(center: centers[0], radius: shape * 0.42));
    outlined(circle, const Color(0xFFE53935));

    final Path triangle = Path()
      ..moveTo(centers[1].dx, cy - shape * 0.46)
      ..lineTo(centers[1].dx + shape * 0.46, cy + shape * 0.38)
      ..lineTo(centers[1].dx - shape * 0.46, cy + shape * 0.38)
      ..close();
    outlined(triangle, const Color(0xFFFDD835));

    final Path square = Path()
      ..addRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(
            center: centers[2],
            width: shape * 0.78,
            height: shape * 0.78,
          ),
          Radius.circular(shape * 0.16),
        ),
      );
    outlined(square, const Color(0xFF1E88E5));
  }

  @override
  bool shouldRepaint(covariant _BoldShapesPainter oldDelegate) => false;
}

class _IslandScenePainter extends CustomPainter {
  const _IslandScenePainter({required this.islandId, required this.deep});

  final String islandId;
  final Color deep;

  @override
  void paint(Canvas canvas, Size size) {
    final Paint white = Paint()
      ..color = Colors.white.withValues(alpha: 0.95)
      ..style = PaintingStyle.fill;
    final Paint whiteStroke = Paint()
      ..color = Colors.white.withValues(alpha: 0.9)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4
      ..strokeCap = StrokeCap.round;
    final Paint deepFill = Paint()..color = deep.withValues(alpha: 0.55);

    switch (islandId) {
      case 'abc':
        _waves(canvas, size, whiteStroke, white);
      case 'words':
        _trees(canvas, size, white, deepFill);
      case 'listen':
        _droplets(canvas, size, white, whiteStroke);
      case 'discovery':
        _shapes(canvas, size, white, deepFill);
      case 'numbers':
        _numberBubbles(canvas, size, white, deepFill);
      default:
        _waves(canvas, size, whiteStroke, white);
    }
  }

  /// Numbers Island fallback scene: soft bubbles carrying ١ ٢ ٣.
  void _numberBubbles(Canvas canvas, Size size, Paint white, Paint deep) {
    final List<(Offset, double, String)> bubbles = <(Offset, double, String)>[
      (Offset(size.width * 0.30, size.height * 0.42), size.height * 0.20, '١'),
      (Offset(size.width * 0.58, size.height * 0.30), size.height * 0.16, '٢'),
      (Offset(size.width * 0.76, size.height * 0.56), size.height * 0.18, '٣'),
    ];
    for (final (Offset center, double radius, String digit) in bubbles) {
      canvas.drawCircle(center, radius, white);
      final TextPainter painter = TextPainter(
        text: TextSpan(
          text: digit,
          style: TextStyle(
            fontSize: radius * 1.15,
            height: 1.0,
            fontWeight: FontWeight.w900,
            color: deep.color,
          ),
        ),
        textDirection: TextDirection.rtl,
      )..layout();
      painter.paint(
        canvas,
        center - Offset(painter.width / 2, painter.height / 2),
      );
    }
  }

  /// Letter Lagoon: two soft wave lines and a few bubbles.
  void _waves(Canvas canvas, Size size, Paint stroke, Paint fill) {
    for (int row = 0; row < 2; row++) {
      final double y = size.height * (0.38 + row * 0.26);
      final Path wave = Path()..moveTo(-4, y);
      for (double x = 0; x <= size.width + 4; x += 8) {
        wave.lineTo(x, y + math.sin((x / size.width) * math.pi * 2) * 5);
      }
      canvas.drawPath(wave, stroke);
    }
    canvas.drawCircle(Offset(size.width * 0.18, size.height * 0.22), 3.5, fill);
    canvas.drawCircle(Offset(size.width * 0.78, size.height * 0.18), 2.5, fill);
    canvas.drawCircle(Offset(size.width * 0.55, size.height * 0.72), 3, fill);
  }

  /// Word Woods: two little trees (trunk + round canopies) and a flower.
  void _trees(Canvas canvas, Size size, Paint white, Paint deep) {
    _tree(
      canvas,
      Offset(size.width * 0.3, size.height * 0.58),
      size.height * 0.34,
      white,
      deep,
    );
    _tree(
      canvas,
      Offset(size.width * 0.7, size.height * 0.62),
      size.height * 0.27,
      white,
      deep,
    );
    canvas.drawCircle(Offset(size.width * 0.88, size.height * 0.28), 3.5, deep);
  }

  void _tree(
    Canvas canvas,
    Offset base,
    double height,
    Paint white,
    Paint deep,
  ) {
    // Trunk.
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(
          center: Offset(base.dx, base.dy + height * 0.28),
          width: height * 0.16,
          height: height * 0.55,
        ),
        const Radius.circular(4),
      ),
      deep,
    );
    // Canopy: two stacked soft circles.
    canvas.drawCircle(
      Offset(base.dx, base.dy - height * 0.18),
      height * 0.42,
      white,
    );
    canvas.drawCircle(
      Offset(base.dx - height * 0.24, base.dy + height * 0.05),
      height * 0.3,
      white,
    );
    canvas.drawCircle(
      Offset(base.dx + height * 0.24, base.dy + height * 0.05),
      height * 0.3,
      white,
    );
  }

  /// Listening Lake: three water droplets and two ripples.
  void _droplets(Canvas canvas, Size size, Paint fill, Paint stroke) {
    _droplet(
      canvas,
      Offset(size.width * 0.26, size.height * 0.42),
      size.height * 0.30,
      fill,
    );
    _droplet(
      canvas,
      Offset(size.width * 0.58, size.height * 0.34),
      size.height * 0.24,
      fill,
    );
    _droplet(
      canvas,
      Offset(size.width * 0.82, size.height * 0.5),
      size.height * 0.18,
      fill,
    );
    for (final double y in <double>[0.78, 0.88]) {
      canvas.drawOval(
        Rect.fromCenter(
          center: Offset(size.width * 0.5, size.height * y),
          width: size.width * 0.7,
          height: 7,
        ),
        stroke,
      );
    }
  }

  void _droplet(Canvas canvas, Offset center, double radius, Paint paint) {
    final Path drop = Path()
      ..moveTo(center.dx, center.dy - radius)
      ..quadraticBezierTo(
        center.dx + radius * 0.85,
        center.dy + radius * 0.1,
        center.dx,
        center.dy + radius * 0.85,
      )
      ..quadraticBezierTo(
        center.dx - radius * 0.85,
        center.dy + radius * 0.1,
        center.dx,
        center.dy - radius,
      )
      ..close();
    canvas.drawPath(drop, paint);
  }

  /// Color Cove: a circle, a triangle and a square, slightly tilted.
  void _shapes(Canvas canvas, Size size, Paint white, Paint deep) {
    canvas.save();
    canvas.translate(size.width * 0.26, size.height * 0.5);
    canvas.rotate(-0.12);
    canvas.drawCircle(Offset.zero, size.height * 0.26, white);
    canvas.restore();

    canvas.save();
    canvas.translate(size.width * 0.56, size.height * 0.46);
    canvas.rotate(0.1);
    final Path triangle = Path()
      ..moveTo(0, -size.height * 0.28)
      ..lineTo(size.height * 0.28, size.height * 0.22)
      ..lineTo(-size.height * 0.28, size.height * 0.22)
      ..close();
    canvas.drawPath(triangle, deep);
    canvas.restore();

    canvas.save();
    canvas.translate(size.width * 0.82, size.height * 0.54);
    canvas.rotate(0.18);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(
          center: Offset.zero,
          width: size.height * 0.42,
          height: size.height * 0.42,
        ),
        const Radius.circular(6),
      ),
      white,
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _IslandScenePainter oldDelegate) =>
      oldDelegate.islandId != islandId || oldDelegate.deep != deep;
}

/// The shared-element banner a game screen shows at its top.
///
/// It is the Hero partner of the island card's [IslandScene] on the
/// home map (same tag `'island-<id>'`), so the scene window flies
/// from the map into the game when the child taps an island — and
/// flies back on the way home.
class IslandHeroBanner extends StatelessWidget {
  const IslandHeroBanner({
    super.key,
    required this.islandId,
    required this.baseColor,
    this.height = 56,
  });

  final String islandId;
  final Color baseColor;
  final double height;

  @override
  Widget build(BuildContext context) {
    return Hero(
      tag: 'island-$islandId',
      child: IslandScene(
        islandId: islandId,
        baseColor: baseColor,
        height: height,
      ),
    );
  }
}

/// A slow, gentle vertical float for decorative bands (bubbles,
/// waves). The movement is barely there on purpose — a few pixels,
/// up and down, over several seconds — and it stops completely in
/// calm mode so the screen stays still.
class AmbientDrift extends StatefulWidget {
  const AmbientDrift({super.key, required this.child, required this.calm});

  final Widget child;
  final bool calm;

  @override
  State<AmbientDrift> createState() => _AmbientDriftState();
}

class _AmbientDriftState extends State<AmbientDrift>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 5200),
    );
    if (!widget.calm) _controller.repeat(reverse: true);
  }

  @override
  void didUpdateWidget(covariant AmbientDrift oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.calm != oldWidget.calm) {
      if (widget.calm) {
        _controller.stop();
      } else {
        _controller.repeat(reverse: true);
      }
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
        final double dy = math.sin(_controller.value * math.pi * 2) * 3.5;
        return Transform.translate(offset: Offset(0, dy), child: child);
      },
      child: widget.child,
    );
  }
}
