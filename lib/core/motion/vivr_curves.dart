import 'package:flutter/material.dart';

/// Weighted, calm luxury motion tokens (no bouncy springs).
class VivrCurves {
  /// Matches cubic-bezier(0.22, 1, 0.36, 1) — Apple/editorial weighted ease-out.
  static const Curve velvet = Cubic(0.22, 1.0, 0.36, 1.0);

  static const Duration cardTransition = Duration(milliseconds: 420);
  static const Duration microPress = Duration(milliseconds: 130);
  static const Duration tabSlide = Duration(milliseconds: 340);

  /// Smooth weighted cross-fade + subtle vertical settle route.
  static Route<T> route<T>(Widget page, {Duration? duration}) {
    return PageRouteBuilder<T>(
      transitionDuration: duration ?? const Duration(milliseconds: 520),
      reverseTransitionDuration: const Duration(milliseconds: 380),
      pageBuilder: (_, __, ___) => page,
      transitionsBuilder: (_, animation, __, child) {
        final curved = CurvedAnimation(parent: animation, curve: velvet);
        return FadeTransition(
          opacity: curved,
          child: SlideTransition(
            position: Tween<Offset>(
              begin: const Offset(0, 0.03),
              end: Offset.zero,
            ).animate(curved),
            child: child,
          ),
        );
      },
    );
  }
}
