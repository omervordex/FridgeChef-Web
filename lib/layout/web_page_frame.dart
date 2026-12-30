import 'package:material_ui/material_ui.dart';

import '../theme/app_spacing.dart';
import 'app_breakpoints.dart';

/// Centers page content and caps width on tablet/desktop.
class WebPageFrame extends StatelessWidget {
  const WebPageFrame({
    super.key,
    required this.child,
    this.maxWidth = maxContentWidth,
    this.padding,
    this.expand = true,
  });

  static const double maxContentWidth = 1240;

  final Widget child;
  final double maxWidth;
  final EdgeInsetsGeometry? padding;
  final bool expand;

  static bool isWide(BuildContext context) =>
      AppBreakpoints.useDesktopShell(MediaQuery.sizeOf(context).width);

  static int gridColumns(double width) {
    if (width >= 1100) return 4;
    if (width >= 820) return 3;
    if (width >= 560) return 2;
    return 1;
  }

  static EdgeInsets pagePadding(BuildContext context) {
    final wide = isWide(context);
    return EdgeInsets.symmetric(
      horizontal: wide ? 28 : AppSpacing.page,
      vertical: wide ? 8 : 0,
    );
  }

  @override
  Widget build(BuildContext context) {
    final wide = isWide(context);
    final content = padding == null
        ? child
        : Padding(padding: padding!, child: child);
    if (!wide) return content;
    return LayoutBuilder(
      builder: (context, constraints) {
        final fill = expand && constraints.maxHeight.isFinite;
        return Align(
          alignment: Alignment.topCenter,
          heightFactor: fill ? null : 1,
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxWidth: maxWidth,
              minHeight: fill ? constraints.maxHeight : 0,
              maxHeight: fill ? constraints.maxHeight : double.infinity,
            ),
            child: content,
          ),
        );
      },
    );
  }
}
