import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../theme/app_motion.dart';

/// GoRouter page with the shared FridgeChef fade + slight rise.
CustomTransitionPage<void> appTransitionPage({
  required GoRouterState state,
  required Widget child,
}) {
  return CustomTransitionPage<void>(
    key: state.pageKey,
    child: child,
    transitionDuration: AppMotion.page,
    reverseTransitionDuration: AppMotion.pageReverse,
    transitionsBuilder: AppMotion.pageTransition,
  );
}

/// Shared animated routes used across FridgeChef.
class AppPageRoute<T> extends PageRouteBuilder<T> {
  AppPageRoute({
    required WidgetBuilder builder,
    super.settings,
    this.fade = true,
    this.slideOffset = const Offset(0.06, 0.02),
    Duration duration = const Duration(milliseconds: 340),
    Duration reverseDuration = const Duration(milliseconds: 280),
  }) : super(
          pageBuilder: (context, animation, secondaryAnimation) =>
              builder(context),
          transitionDuration: duration,
          reverseTransitionDuration: reverseDuration,
          transitionsBuilder: (context, animation, secondaryAnimation, child) {
            final curved = CurvedAnimation(
              parent: animation,
              curve: Curves.easeOutCubic,
              reverseCurve: Curves.easeInCubic,
            );
            final secondaryCurved = CurvedAnimation(
              parent: secondaryAnimation,
              curve: Curves.easeOutCubic,
            );

            Widget content = child;
            if (fade) {
              content = FadeTransition(opacity: curved, child: content);
            }

            content = SlideTransition(
              position: Tween<Offset>(
                begin: slideOffset,
                end: Offset.zero,
              ).animate(curved),
              child: content,
            );

            // Slight scale-out of the page underneath for depth.
            return ScaleTransition(
              scale: Tween<double>(begin: 1, end: 0.97).animate(secondaryCurved),
              child: FadeTransition(
                opacity: Tween<double>(begin: 1, end: 0.88).animate(
                  secondaryCurved,
                ),
                child: content,
              ),
            );
          },
        );

  final bool fade;
  final Offset slideOffset;
}

/// Soft fade used for splash / auth handoffs.
class AppFadeRoute<T> extends PageRouteBuilder<T> {
  AppFadeRoute({
    required WidgetBuilder builder,
    super.settings,
    Duration duration = const Duration(milliseconds: 420),
  }) : super(
          pageBuilder: (context, animation, secondaryAnimation) =>
              builder(context),
          transitionDuration: duration,
          reverseTransitionDuration: duration,
          transitionsBuilder: (context, animation, secondaryAnimation, child) {
            final curved = CurvedAnimation(
              parent: animation,
              curve: Curves.easeOutCubic,
            );
            return FadeTransition(
              opacity: curved,
              child: ScaleTransition(
                scale: Tween<double>(begin: 0.985, end: 1).animate(curved),
                child: child,
              ),
            );
          },
        );
}
