import 'package:flutter/material.dart';

/// Gentle route transitions for the whole app (Step 2d).
///
/// Every screen change uses the same soft fade with a tiny settle
/// (scale 0.98 → 1.0) instead of the default Material slide, so there
/// is never a jarring flash or a white/black gap between screens: the
/// incoming page fades in over the previous one, and every page
/// paints its own background colour. In calm mode the transition runs
/// slower (500ms instead of 320ms) to match the gentler pacing.
class GentlePageRoute<T> extends PageRouteBuilder<T> {
  GentlePageRoute({
    required Widget page,
    required bool calm,
    super.settings,
  }) : super(
          pageBuilder: (context, animation, secondaryAnimation) => page,
          transitionDuration: Duration(
            milliseconds: calm ? 500 : 320,
          ),
          reverseTransitionDuration: Duration(
            milliseconds: calm ? 500 : 320,
          ),
          transitionsBuilder:
              (context, animation, secondaryAnimation, child) {
            final CurvedAnimation curved = CurvedAnimation(
              parent: animation,
              curve: calm ? Curves.easeInOut : Curves.easeOutCubic,
            );
            return FadeTransition(
              opacity: curved,
              child: ScaleTransition(
                scale: Tween<double>(begin: 0.98, end: 1.0).animate(curved),
                child: child,
              ),
            );
          },
        );
}
