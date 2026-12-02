import 'package:flutter/material.dart';

import '../utils/app_colors.dart';

/// Gentle route transitions for the whole app (Step 2d).
///
/// Every screen change uses the same soft fade with a tiny settle
/// (scale 0.98 → 1.0) instead of the default Material slide, so there
/// is never a jarring flash or a white/black gap between screens: the
/// route is non-opaque, so the previous page remains painted while
/// the incoming page fades over it (and remains painted again during
/// a reverse/swipe-back pop). Every page also paints its own cream
/// background, and MaterialApp paints cream behind the Navigator.
/// In calm mode the transition runs
/// slower (560ms instead of 320ms) to match the gentler pacing.
class GentlePageRoute<T> extends PageRouteBuilder<T> {
  GentlePageRoute({required Widget page, required bool calm, super.settings})
    : super(
        opaque: false,
        barrierDismissible: false,
        barrierColor: Colors.transparent,
        pageBuilder: (context, animation, secondaryAnimation) => page,
        transitionDuration: Duration(milliseconds: calm ? 560 : 320),
        reverseTransitionDuration: Duration(milliseconds: calm ? 560 : 320),
        transitionsBuilder: (context, animation, secondaryAnimation, child) {
          final CurvedAnimation curved = CurvedAnimation(
            parent: animation,
            curve: calm ? Curves.easeInOut : Curves.easeOutCubic,
          );
          return FadeTransition(
            opacity: curved,
            child: ScaleTransition(
              scale: Tween<double>(
                begin: calm ? 0.997 : 0.98,
                end: 1.0,
              ).animate(curved),
              child: child,
            ),
          );
        },
      );
}

/// Shows a dialog with the same gentle fade/settle language as page
/// navigation. The barrier is a soft warm brown rather than harsh
/// black, and Calm Mode slows the entrance and exit.
Future<T?> showGentleDialog<T>({
  required BuildContext context,
  required WidgetBuilder builder,
  required bool calm,
  bool barrierDismissible = true,
}) {
  final Duration duration = Duration(milliseconds: calm ? 560 : 320);
  return showGeneralDialog<T>(
    context: context,
    barrierDismissible: barrierDismissible,
    barrierLabel: MaterialLocalizations.of(context).modalBarrierDismissLabel,
    barrierColor: AppColors.ink.withValues(alpha: 0.28),
    transitionDuration: duration,
    pageBuilder: (dialogContext, animation, secondaryAnimation) {
      return builder(dialogContext);
    },
    transitionBuilder: (context, animation, secondaryAnimation, child) {
      final CurvedAnimation curved = CurvedAnimation(
        parent: animation,
        curve: calm ? Curves.easeInOut : Curves.easeOutCubic,
        reverseCurve: Curves.easeInCubic,
      );
      return FadeTransition(
        opacity: curved,
        child: ScaleTransition(
          scale: Tween<double>(
            begin: calm ? 0.993 : 0.96,
            end: 1.0,
          ).animate(curved),
          child: child,
        ),
      );
    },
  );
}
