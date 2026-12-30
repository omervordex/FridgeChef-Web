import 'package:material_ui/material_ui.dart';

import '../theme/app_motion.dart';
import '../theme/app_shadows.dart';

/// Fade + slight rise used for grouped content, not every leaf widget.
class AppFadeIn extends StatefulWidget {
  const AppFadeIn({
    super.key,
    required this.child,
    this.delay = Duration.zero,
    this.offset = const Offset(0, 8),
  });

  final Widget child;
  final Duration delay;
  final Offset offset;

  @override
  State<AppFadeIn> createState() => _AppFadeInState();
}

class _AppFadeInState extends State<AppFadeIn>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _opacity;
  late final Animation<Offset> _slide;
  bool _started = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: AppMotion.entrance);
    final curved = CurvedAnimation(parent: _controller, curve: AppMotion.enter);
    _opacity = curved;
    _slide = Tween<Offset>(begin: widget.offset, end: Offset.zero).animate(curved);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    if (AppMotion.reduce(context)) {
      _controller.value = 1;
      return;
    }
    if (widget.delay == Duration.zero) {
      _controller.forward();
      return;
    }
    Future<void>.delayed(widget.delay, () {
      if (!mounted || AppMotion.reduce(context)) return;
      _controller.forward();
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: _opacity,
      child: AnimatedBuilder(
        animation: _slide,
        builder: (context, child) {
          return Transform.translate(offset: _slide.value, child: child);
        },
        child: widget.child,
      ),
    );
  }
}

/// Replays a short fade when [identity] changes without keeping the previous
/// child alive. Safe for GoRouter shells that own navigator keys.
class AppContentSwitch extends StatefulWidget {
  const AppContentSwitch({
    super.key,
    required this.identity,
    required this.child,
  });

  final Object identity;
  final Widget child;

  @override
  State<AppContentSwitch> createState() => _AppContentSwitchState();
}

class _AppContentSwitchState extends State<AppContentSwitch>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _opacity;
  late final Animation<Offset> _slide;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: AppMotion.page);
    final curved = CurvedAnimation(parent: _controller, curve: AppMotion.enter);
    _opacity = curved;
    _slide = Tween<Offset>(
      begin: const Offset(0, 6),
      end: Offset.zero,
    ).animate(curved);
    _controller.forward();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _controller.duration = AppMotion.duration(context, AppMotion.page);
  }

  @override
  void didUpdateWidget(covariant AppContentSwitch oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.identity == widget.identity) return;
    if (AppMotion.reduce(context)) {
      _controller.value = 1;
      return;
    }
    _controller.forward(from: 0);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: _opacity,
      child: AnimatedBuilder(
        animation: _slide,
        builder: (context, child) {
          return Transform.translate(offset: _slide.value, child: child);
        },
        child: widget.child,
      ),
    );
  }
}

/// Desktop hover lift for interactive cards. Layout size stays unchanged.
class AppHoverLift extends StatefulWidget {
  const AppHoverLift({
    super.key,
    required this.child,
    this.enabled = true,
  });

  final Widget child;
  final bool enabled;

  @override
  State<AppHoverLift> createState() => _AppHoverLiftState();
}

class _AppHoverLiftState extends State<AppHoverLift> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    if (!widget.enabled) return widget.child;
    final reduce = AppMotion.reduce(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final lifted = _hovered && !reduce;

    return MouseRegion(
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      cursor: SystemMouseCursors.click,
      child: AnimatedContainer(
        duration: AppMotion.duration(context, AppMotion.fast),
        curve: AppMotion.enter,
        transform: Matrix4.translationValues(0, lifted ? -2 : 0, 0),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          boxShadow: lifted ? AppShadows.card(isDark: isDark) : null,
        ),
        child: widget.child,
      ),
    );
  }
}

/// Cross-fades loading, empty, and ready content without fake delays.
class AppStateSwitcher extends StatelessWidget {
  const AppStateSwitcher({
    super.key,
    required this.child,
  });

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return AnimatedSwitcher(
      duration: AppMotion.duration(context, AppMotion.medium),
      switchInCurve: AppMotion.enter,
      switchOutCurve: AppMotion.exit,
      child: child,
    );
  }
}
