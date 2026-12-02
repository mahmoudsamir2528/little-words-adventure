import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../services/progress/settings_service.dart';
import '../utils/app_colors.dart';
import '../utils/constants.dart';

/// Finn's expression states.
enum MascotExpression { happy, cheer, curious, encourage }

/// One-shot Finn motions layered over the idle breathing/bobbing.
enum MascotMotion {
  /// No one-shot motion; only the gentle idle life.
  idle,

  /// A greeting wave. Uses the existing waving-paw artwork briefly,
  /// with a small tilt/bob, then returns to [MascotWidget.expression].
  greeting,

  /// A happy bounce for celebrations/right answers.
  celebrate,
}

/// Finn the Fox — the app's companion mascot.
///
/// The four expression images have solid sky-blue backgrounds (no
/// transparency), so Finn is always shown in a soft circular frame.
/// Motion is code-driven and deliberately restrained:
///
/// - idle breathing/bobbing (almost still in Calm Mode);
/// - a greeting wave using the existing waving-paw image;
/// - a one-shot happy bounce when Finn becomes cheerful;
/// - a gentle tilt for curious/encouraging expressions and taps.
///
/// There is intentionally no fake blink overlay: the eye positions
/// differ between expression images, so painted eyelids would look
/// misaligned/creepy rather than alive.
class MascotWidget extends StatefulWidget {
  const MascotWidget({
    super.key,
    this.expression = MascotExpression.happy,
    this.size = 180,
    this.animate = true,
    this.motion = MascotMotion.idle,
    this.motionNonce = 0,
    this.onTap,
  });

  final MascotExpression expression;
  final double size;

  /// Whether the idle breathing/bobbing loop runs. One-shot greeting
  /// and celebration motions can still play when this is false (for
  /// example in an end-of-round dialog).
  final bool animate;

  final MascotMotion motion;

  /// Change this value to replay [motion] without changing expression.
  final int motionNonce;

  final VoidCallback? onTap;

  @override
  State<MascotWidget> createState() => _MascotWidgetState();
}

class _MascotWidgetState extends State<MascotWidget>
    with TickerProviderStateMixin {
  late final AnimationController _idleController;
  late final AnimationController _actionController;
  MascotMotion _activeMotion = MascotMotion.idle;
  bool _calm = false;
  bool _dependenciesReady = false;

  static const Map<MascotExpression, String> _assets = {
    MascotExpression.happy: AppConstants.mascotHappy,
    MascotExpression.cheer: AppConstants.mascotCheer,
    MascotExpression.curious: AppConstants.mascotCurious,
    MascotExpression.encourage: AppConstants.mascotEncourage,
  };

  @override
  void initState() {
    super.initState();
    _idleController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2400),
    );
    _actionController =
        AnimationController(
          vsync: this,
          duration: const Duration(milliseconds: 760),
        )..addStatusListener((status) {
          if (status == AnimationStatus.completed && mounted) {
            setState(() => _activeMotion = MascotMotion.idle);
          }
        });
    if (widget.motion != MascotMotion.idle) {
      _activeMotion = widget.motion;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _playAction(widget.motion);
      });
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final bool calm = context.watch<SettingsService>().calmMode;
    final bool changed = !_dependenciesReady || calm != _calm;
    _dependenciesReady = true;
    _calm = calm;
    if (changed) _syncIdleMotion();
  }

  @override
  void didUpdateWidget(covariant MascotWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.animate != oldWidget.animate) {
      _syncIdleMotion();
    }

    final bool motionRequested =
        widget.motion != MascotMotion.idle &&
        (widget.motion != oldWidget.motion ||
            widget.motionNonce != oldWidget.motionNonce);
    if (motionRequested) {
      _playAction(widget.motion);
      return;
    }

    if (widget.expression != oldWidget.expression) {
      if (widget.expression == MascotExpression.cheer) {
        _playAction(MascotMotion.celebrate);
      } else if (widget.expression == MascotExpression.encourage ||
          widget.expression == MascotExpression.curious) {
        // Reuse the greeting tilt at a smaller amplitude as a gentle
        // nod/tilt; the expression image itself does not switch.
        _playAction(MascotMotion.greeting, useGreetingArt: false);
      }
    }
  }

  void _syncIdleMotion() {
    _idleController.duration = Duration(milliseconds: _calm ? 5200 : 2400);
    if (!widget.animate) {
      _idleController.stop();
      _idleController.value = 0;
      return;
    }
    if (!_idleController.isAnimating) {
      _idleController.repeat(reverse: true);
    }
  }

  void _playAction(MascotMotion motion, {bool useGreetingArt = true}) {
    if (motion == MascotMotion.idle) return;
    setState(() {
      _activeMotion = motion;
      _useGreetingArt = useGreetingArt;
    });
    _actionController.duration = Duration(
      milliseconds: switch (motion) {
        MascotMotion.greeting => _calm ? 820 : 920,
        MascotMotion.celebrate => _calm ? 700 : 760,
        MascotMotion.idle => 1,
      },
    );
    _actionController.forward(from: 0);
  }

  bool _useGreetingArt = true;

  @override
  void dispose() {
    _idleController.dispose();
    _actionController.dispose();
    super.dispose();
  }

  String get _assetPath {
    if (_activeMotion == MascotMotion.greeting && _useGreetingArt) {
      // finn_encourage is the waving-paw pose.
      return AppConstants.mascotEncourage;
    }
    return _assets[widget.expression]!;
  }

  @override
  Widget build(BuildContext context) {
    final bool calm = context.watch<SettingsService>().calmMode;
    final bool reduceMotion =
        MediaQuery.maybeOf(context)?.disableAnimations ?? false;

    final Widget fox = ClipOval(
      child: AnimatedSwitcher(
        duration: Duration(milliseconds: calm ? 320 : 180),
        switchInCurve: Curves.easeOut,
        switchOutCurve: Curves.easeIn,
        transitionBuilder: (child, animation) {
          return FadeTransition(
            opacity: animation,
            child: ScaleTransition(
              scale: Tween<double>(begin: 0.985, end: 1.0).animate(animation),
              child: child,
            ),
          );
        },
        child: Image.asset(
          _assetPath,
          key: ValueKey<String>(_assetPath),
          width: widget.size,
          height: widget.size,
          fit: BoxFit.cover,
          alignment: Alignment.center,
          errorBuilder: (context, error, stackTrace) => Container(
            width: widget.size,
            height: widget.size,
            color: const Color(0xFFBFE6F5),
            alignment: Alignment.center,
            child: Icon(
              Icons.pets_rounded,
              size: widget.size * 0.42,
              color: const Color(0xFF9A3412),
            ),
          ),
        ),
      ),
    );

    final Widget framed = Container(
      width: widget.size,
      height: widget.size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: AppColors.card(calm),
        border: Border.all(color: AppColors.card(calm), width: 6),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: calm ? 0.05 : 0.12),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: fox,
    );

    final Widget animated = AnimatedBuilder(
      animation: Listenable.merge(<Listenable>[
        _idleController,
        _actionController,
      ]),
      builder: (context, child) {
        if (reduceMotion) return child!;

        // Idle breathing/bobbing. Calm Mode is almost still: less
        // than a pixel of travel and a barely perceptible breath.
        final double idle = Curves.easeInOut.transform(_idleController.value);
        double dy = widget.animate ? -idle * (calm ? 0.45 : 3.4) : 0;
        double scale = widget.animate
            ? 1.0 + (idle * (calm ? 0.001 : 0.011))
            : 1.0;
        double angle = 0;

        final double action = _actionController.value;
        if (_activeMotion == MascotMotion.greeting && action > 0) {
          final double wave =
              math.sin(action * math.pi * 3) * math.sin(action * math.pi);
          angle += wave * (calm ? 0.012 : 0.045);
          dy -= math.sin(action * math.pi) * (calm ? 0.8 : 3.5);
          scale += math.sin(action * math.pi) * (calm ? 0.002 : 0.012);
        } else if (_activeMotion == MascotMotion.celebrate && action > 0) {
          // One soft hop with a tiny squash/settle, never a spin or
          // elastic overshoot in Calm Mode.
          final double hop = math.sin(action * math.pi);
          dy -= hop * (calm ? 2.0 : 9.0);
          scale += hop * (calm ? 0.005 : 0.028);
          angle += math.sin(action * math.pi * 2) * (calm ? 0.005 : 0.022);
        }

        return Transform.translate(
          offset: Offset(0, dy),
          child: Transform.rotate(
            angle: angle,
            child: Transform.scale(
              scale: scale,
              alignment: Alignment.bottomCenter,
              child: child,
            ),
          ),
        );
      },
      child: framed,
    );

    return Semantics(
      image: true,
      button: widget.onTap != null,
      label: 'Finn the Fox',
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () {
          _playAction(MascotMotion.greeting, useGreetingArt: false);
          widget.onTap?.call();
        },
        child: animated,
      ),
    );
  }
}
