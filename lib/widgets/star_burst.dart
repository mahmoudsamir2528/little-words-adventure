import 'package:flutter/material.dart';

/// A cheerful star celebration: a star pops in, spins gently, and
/// settles. Used when the child earns a star (Steps 2b/2c).
class StarBurst extends StatelessWidget {
  const StarBurst({super.key, this.size = 96});

  final double size;

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0.0, end: 1.0),
      duration: const Duration(milliseconds: 700),
      curve: Curves.elasticOut,
      builder: (context, value, child) {
        return Transform.scale(
          scale: value,
          child: Transform.rotate(
            angle: (1 - value) * 0.6,
            child: child,
          ),
        );
      },
      child: Icon(
        Icons.star_rounded,
        size: size,
        color: const Color(0xFFFFD93D),
        shadows: const [
          Shadow(color: Color(0xFFFFB300), blurRadius: 18),
        ],
      ),
    );
  }
}
