import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../services/progress/settings_service.dart';
import '../utils/constants.dart';

/// Finn's expression states.
enum MascotExpression { happy, cheer, curious, encourage }

/// Finn the Fox — the app's companion mascot.
///
/// Shows one of four expression images inside a soft circular frame,
/// with code-driven life:
/// - **Idle bounce** — a gentle up-and-down float so Finn always feels alive.
/// - **Wiggle** — a quick side-to-side wiggle when tapped (or on demand).
/// - **Blink** — every few seconds two small fur-coloured ovals briefly
///   cover the eyes (positions tuned to the generated art: eyes sit at
///   roughly 36%/64% width and 37% height of the square image).
///
/// The images have a solid sky-blue background (no transparency), so
/// they are always shown inside a circular/rounded frame.
class MascotWidget extends StatefulWidget {
  const MascotWidget({
    super.key,
    this.expression = MascotExpression.happy,
    this.size = 180,
    this.animate = true,
    this.onTap,
  });

  final MascotExpression expression;
  final double size;
  final bool animate;
  final VoidCallback? onTap;

  @override
  State<MascotWidget> createState() => _MascotWidgetState();
}

class _MascotWidgetState extends State<MascotWidget>
    with SingleTickerProviderStateMixin {
  late final AnimationController _bounceController;
  late final Animation<double> _bounce;
  Timer? _blinkTimer;
  Timer? _blinkOffTimer;
  bool _blinking = false;
  double _wiggleAngle = 0.0;

  static const Map<MascotExpression, String> _assets = {
    MascotExpression.happy: AppConstants.mascotHappy,
    MascotExpression.cheer: AppConstants.mascotCheer,
    MascotExpression.curious: AppConstants.mascotCurious,
    MascotExpression.encourage: AppConstants.mascotEncourage,
  };

  @override
  void initState() {
    super.initState();
    _bounceController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1600),
    )..repeat(reverse: true);
    _bounce = Tween<double>(begin: 0.0, end: -8.0).animate(
      CurvedAnimation(parent: _bounceController, curve: Curves.easeInOut),
    );
    if (widget.animate) {
      _scheduleBlink();
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Calm mode: Finn floats much more slowly (the bounce controller
    // runs ~1.75x slower). The amplitude is softened in build().
    final bool calm = context.read<SettingsService>().calmMode;
    _bounceController.duration = Duration(milliseconds: calm ? 2800 : 1600);
  }

  void _scheduleBlink() {
    _blinkTimer = Timer(const Duration(milliseconds: 3400), () {
      if (!mounted) return;
      setState(() => _blinking = true);
      _blinkOffTimer = Timer(const Duration(milliseconds: 150), () {
        if (!mounted) return;
        setState(() => _blinking = false);
        _scheduleBlink();
      });
    });
  }

  void _wiggle() {
    setState(() => _wiggleAngle = 0.10);
    Future<void>.delayed(const Duration(milliseconds: 90), () {
      if (mounted) setState(() => _wiggleAngle = -0.10);
    });
    Future<void>.delayed(const Duration(milliseconds: 180), () {
      if (mounted) setState(() => _wiggleAngle = 0.0);
    });
  }

  @override
  void dispose() {
    _blinkTimer?.cancel();
    _blinkOffTimer?.cancel();
    _bounceController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // In calm mode Finn's float is smaller as well as slower.
    final bool calm = context.watch<SettingsService>().calmMode;
    final double bounceScale = calm ? 0.4 : 1.0;

    final Widget fox = ClipOval(
      child: Stack(
        fit: StackFit.expand,
        children: [
          Image.asset(
            _assets[widget.expression]!,
            fit: BoxFit.cover,
            errorBuilder: (context, error, stackTrace) => Container(
              color: const Color(0xFFBFE6F5),
              alignment: Alignment.center,
              child: Text('🦊', style: TextStyle(fontSize: widget.size * 0.55)),
            ),
          ),
          // Blink overlay: fur-coloured ovals over the eyes.
          AnimatedOpacity(
            opacity: _blinking ? 1.0 : 0.0,
            duration: const Duration(milliseconds: 80),
            child: Stack(
              children: [
                Positioned(
                  left: widget.size * 0.30,
                  top: widget.size * 0.335,
                  child: _blinkOval(),
                ),
                Positioned(
                  left: widget.size * 0.60,
                  top: widget.size * 0.335,
                  child: _blinkOval(),
                ),
              ],
            ),
          ),
        ],
      ),
    );

    final Widget framed = Container(
      width: widget.size,
      height: widget.size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: Colors.white,
        border: Border.all(color: Colors.white, width: 6),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.12),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: fox,
    );

    final Widget animated = widget.animate
        ? AnimatedBuilder(
            animation: _bounce,
            builder: (context, child) => Transform.translate(
              offset: Offset(0, _bounce.value * bounceScale),
              child: Transform.rotate(angle: _wiggleAngle, child: child),
            ),
            child: framed,
          )
        : framed;

    return GestureDetector(
      onTap: () {
        _wiggle();
        widget.onTap?.call();
      },
      child: animated,
    );
  }

  Widget _blinkOval() {
    return Container(
      width: widget.size * 0.10,
      height: widget.size * 0.035,
      decoration: BoxDecoration(
        color: const Color(0xFFF2A65A),
        borderRadius: BorderRadius.circular(widget.size * 0.02),
      ),
    );
  }
}
