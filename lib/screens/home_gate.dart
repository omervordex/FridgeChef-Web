import 'package:material_ui/material_ui.dart';

import '../layout/app_breakpoints.dart';
import 'dashboard_screen.dart';
import 'home_screen.dart';

/// `/home` keeps the existing mobile discovery experience and opens the
/// desktop dashboard from tablet widths upward.
class HomeGate extends StatelessWidget {
  const HomeGate({super.key});

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    if (AppBreakpoints.isMobile(width)) {
      return const HomeScreen();
    }
    return const DashboardScreen();
  }
}
