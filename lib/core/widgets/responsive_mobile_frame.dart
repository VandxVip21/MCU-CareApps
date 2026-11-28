import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';

/// Pembungkus responsif agar pada layar lebar (> 600 px, mis. desktop/tablet)
/// antarmuka MCU-Care tetap terpusat dalam bingkai mobile maks 480 px
/// dengan latar netral di kiri-kanan, sementara layar sempit tetap penuh.
class ResponsiveMobileFrame extends StatelessWidget {
  const ResponsiveMobileFrame({
    super.key,
    required this.child,
  });

  static const double desktopBreakpoint = 600;
  static const double maxMobileWidth = 480;
  static const Color outerCanvasColor = Color(0xFFEEF2F6);

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final mediaQuery = MediaQuery.of(context);
    final screenWidth = mediaQuery.size.width;

    if (screenWidth <= desktopBreakpoint) {
      return child;
    }

    final frameWidth = math.min(screenWidth, maxMobileWidth);

    return ColoredBox(
      color: outerCanvasColor,
      child: Center(
        child: Container(
          width: frameWidth,
          height: mediaQuery.size.height,
          decoration: BoxDecoration(
            color: AppColors.background,
            border: const Border.symmetric(
              vertical: BorderSide(color: AppColors.border, width: 1),
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.06),
                blurRadius: 24,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          clipBehavior: Clip.antiAlias,
          child: MediaQuery(
            data: mediaQuery.copyWith(
              size: Size(frameWidth, mediaQuery.size.height),
            ),
            child: child,
          ),
        ),
      ),
    );
  }
}
