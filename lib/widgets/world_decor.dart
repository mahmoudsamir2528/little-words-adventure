import 'dart:math' as math;

import 'package:flutter/material.dart';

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
    final Color cloudColor = Colors.white.withValues(alpha: 0.85);

    // Sun: soft disc with short rounded rays, top-right.
    final Offset sunCenter = Offset(size.width * 0.86, size.height * 0.075);
    final double sunRadius = size.width * 0.075;
    final Paint rayPaint = Paint()
      ..color = sunColor.withValues(alpha: 0.75)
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
        .withValues(alpha: 0.5);
    final Color frontHill = (calm ? AppColors.calmMint : AppColors.grass)
        .withValues(alpha: 0.55);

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
      ..color = Colors.white.withValues(alpha: 0.8);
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

/// A small rounded scene window for an island card.
///
/// [islandId] picks the scene: 'abc' waves, 'words' trees,
/// 'listen' droplets, 'discovery' shapes. The scene is drawn in
/// white and a deeper shade of the island colour so it reads clearly
/// on the coloured card.
class IslandScene extends StatelessWidget {
  const IslandScene({
    super.key,
    required this.islandId,
    required this.baseColor,
    this.height = 64,
  });

  final String islandId;
  final Color baseColor;
  final double height;

  String get _assetPath {
    switch (islandId) {
      case 'words':
        return 'assets/images/islands/island_woods.png';
      case 'listen':
        return 'assets/images/islands/island_lake.png';
      case 'discovery':
        return 'assets/images/islands/island_cove.png';
      case 'abc':
      default:
        return 'assets/images/islands/island_lagoon.png';
    }
  }

  Widget _fallbackScene() {
    return CustomPaint(
      painter: _IslandScenePainter(
        islandId: islandId,
        deep: Color.lerp(baseColor, Colors.black, 0.22) ?? baseColor,
      ),
      child: const SizedBox.expand(),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      height: height,
      decoration: BoxDecoration(
        color: AppColors.cream.withValues(alpha: 0.94),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.85),
          width: 2,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.08),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(18),
        child: Image.asset(
          _assetPath,
          fit: BoxFit.contain,
          errorBuilder: (context, error, stackTrace) => _fallbackScene(),
        ),
      ),
    );
  }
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
      default:
        _waves(canvas, size, whiteStroke, white);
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
        final double dy = math.sin(_controller.value * math.pi * 2) * 5.0;
        return Transform.translate(offset: Offset(0, dy), child: child);
      },
      child: widget.child,
    );
  }
}
