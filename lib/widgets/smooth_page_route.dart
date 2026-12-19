import 'package:flutter/material.dart';

/// Custom page route with smooth fade + slide transitions.
/// Matches the app's entrance animation language (easeOutCubic, subtle slide).
class SmoothPageRoute<T> extends PageRouteBuilder<T> {
  final Widget page;

  SmoothPageRoute({required this.page, RouteSettings? settings})
      : super(
          settings: settings,
          transitionDuration: const Duration(milliseconds: 350),
          reverseTransitionDuration: const Duration(milliseconds: 250),
          pageBuilder: (context, animation, secondaryAnimation) => page,
          transitionsBuilder: (context, animation, secondaryAnimation, child) {
            const begin = Offset(0.0, 0.04);
            const end = Offset.zero;
            const curve = Curves.easeOutCubic;

            final tween = Tween(begin: begin, end: end)
                .chain(CurveTween(curve: curve));
            final offsetAnimation = animation.drive(tween);

            return FadeTransition(
              opacity: CurvedAnimation(
                parent: animation,
                curve: curve,
              ),
              child: SlideTransition(
                position: offsetAnimation,
                child: child,
              ),
            );
          },
        );
}

/// Helper to push a page with the smooth transition.
extension NavigatorSmoothPush on NavigatorState {
  Future<T?> pushSmooth<T>(Widget page, {RouteSettings? settings}) {
    return push<T>(SmoothPageRoute<T>(page: page, settings: settings));
  }

  Future<T?> pushReplacementSmooth<T, TO>(Widget page, {RouteSettings? settings}) {
    return pushReplacement<T, TO>(
      SmoothPageRoute<T>(page: page, settings: settings),
    );
  }
}
