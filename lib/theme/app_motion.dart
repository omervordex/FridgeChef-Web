import 'package:material_ui/material_ui.dart';

/// Shared motion tokens for FridgeChef. Durations stay short so navigation
/// remains responsive, and every helper collapses when the user prefers
/// reduced motion.
class AppMotion {
  AppMotion._();

  static const Duration instant = Duration(milliseconds: 120);
  static const Duration fast = Duration(milliseconds: 160);
  static const Duration medium = Duration(milliseconds: 220);
  static const Duration page = Duration(milliseconds: 240);
  static const Duration pageReverse = Duration(milliseconds: 180);
  static const Duration entrance = Duration(milliseconds: 280);

  static const Curve enter = Curves.easeOutCubic;
  static const Curve exit = Curves.easeInCubic;

  static bool reduce(BuildContext context) {
    return MediaQuery.disableAnimationsOf(context);
  }

  static Duration duration(BuildContext context, Duration value) {
    return reduce(context) ? Duration.zero : value;
  }

  static AnimationStyle overlayStyle(BuildContext context) {
    if (reduce(context)) return AnimationStyle.noAnimation;
    return const AnimationStyle(
      duration: medium,
      reverseDuration: fast,
      curve: enter,
      reverseCurve: exit,
    );
  }

  static Widget pageTransition(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    if (reduce(context)) return child;
    final curved = CurvedAnimation(
      parent: animation,
      curve: enter,
      reverseCurve: exit,
    );
    return FadeTransition(
      opacity: curved,
      child: SlideTransition(
        position: Tween<Offset>(
          begin: const Offset(0, 0.012),
          end: Offset.zero,
        ).animate(curved),
        child: child,
      ),
    );
  }
}
