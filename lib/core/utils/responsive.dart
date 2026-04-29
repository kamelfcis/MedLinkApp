import 'package:flutter/widgets.dart';

class Responsive {
  const Responsive._();

  static bool isCompact(BuildContext context) =>
      MediaQuery.sizeOf(context).width <= 360;

  static bool isTablet(BuildContext context) =>
      MediaQuery.sizeOf(context).width >= 600;

  static double horizontalPadding(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    if (width <= 360) return 16;
    if (width <= 420) return 20;
    return 24;
  }

  static double authCardMaxWidth(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    if (width <= 430) return width;
    if (width <= 700) return 460;
    return 520;
  }

  static double navBarHeight(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    if (width <= 360) return 66;
    if (width <= 430) return 70;
    return 74;
  }
}
