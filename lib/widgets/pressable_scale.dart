import 'package:flutter/widgets.dart';
import 'package:provider/provider.dart';

import '../services/progress/settings_service.dart';

/// Shared tactile press feedback for cards, tiles, and buttons.
///
/// The child is scaled down immediately on pointer-down and springs
/// back on release. This is a transform only: it never changes layout,
/// delays the tap callback, or blocks the underlying button. When
/// [onTap] is null the widget is a passive [Listener], which makes it
/// safe to wrap Material buttons without stealing their gestures.
///
/// Calm Mode (and the platform reduced-motion setting) uses a much
/// smaller, slower, non-overshooting press.
class PressableScale extends StatefulWidget {
  const PressableScale({
    super.key,
    required this.child,
    this.onTap,
    this.enabled = true,
    this.semanticsLabel,
    this.selected,
  });

  final Widget child;
  final VoidCallback? onTap;
  final bool enabled;
  final String? semanticsLabel;
  final bool? selected;

  @override
  State<PressableScale> createState() => _PressableScaleState();
}

class _PressableScaleState extends State<PressableScale> {
  bool _pressed = false;

  bool _calmMode(BuildContext context) {
    try {
      return context.watch<SettingsService>().calmMode;
    } on ProviderNotFoundException {
      // The helper is also useful in isolated widget tests/previews
      // where app services have not been provided.
      return false;
    }
  }

  void _setPressed(bool pressed) {
    if (!widget.enabled || _pressed == pressed) return;
    setState(() => _pressed = pressed);
  }

  @override
  void didUpdateWidget(covariant PressableScale oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!widget.enabled && _pressed) {
      _pressed = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final bool calm = _calmMode(context);
    final bool reduceMotion =
        MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    final double targetScale = !_pressed || reduceMotion
        ? 1.0
        : calm
        ? 0.985
        : 0.96;

    Widget result = AnimatedScale(
      scale: targetScale,
      duration: Duration(milliseconds: calm ? 190 : 130),
      curve: calm || reduceMotion ? Curves.easeOut : Curves.easeOutBack,
      child: widget.child,
    );

    if (widget.onTap != null) {
      result = GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: (_) => _setPressed(true),
        onTapUp: (_) => _setPressed(false),
        onTapCancel: () => _setPressed(false),
        onTap: widget.enabled ? widget.onTap : null,
        child: result,
      );
    } else {
      result = Listener(
        behavior: HitTestBehavior.translucent,
        onPointerDown: (_) => _setPressed(true),
        onPointerUp: (_) => _setPressed(false),
        onPointerCancel: (_) => _setPressed(false),
        child: result,
      );
    }

    if (widget.semanticsLabel != null) {
      result = Semantics(
        button: widget.onTap != null,
        enabled: widget.enabled,
        selected: widget.selected,
        label: widget.semanticsLabel,
        child: result,
      );
    }
    return result;
  }
}
