/// Viewport breakpoints for the FridgeChef desktop web layout.
///
/// Widths follow the product targets: large desktop, standard desktop,
/// tablet, and the existing mobile experience.
class AppBreakpoints {
  AppBreakpoints._();

  static const double mobile = 768;
  static const double tablet = 768;
  static const double desktop = 1280;
  static const double largeDesktop = 1440;

  static const double sidebarExpanded = 248;
  static const double sidebarCompact = 84;
  static const double aiPanel = 332;
  static const double aiPanelCompact = 300;

  static bool isMobile(double width) => width < mobile;
  static bool isTablet(double width) => width >= tablet && width < desktop;
  static bool isDesktop(double width) => width >= desktop;
  static bool isLargeDesktop(double width) => width >= largeDesktop;

  static bool useDesktopShell(double width) => width >= tablet;
}
