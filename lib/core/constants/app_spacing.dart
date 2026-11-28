import 'package:material_ui/material_ui.dart';

import 'app_radius.dart';

/// Skala jarak & dimensi terpusat MCU-Care.
///
/// Diukur dari gambar referensi Figma (Frame 1 "Log In" & Frame 2 "Sign up"):
/// - screenHorizontal : 24 px (padding kiri-kanan halaman auth)
/// - labelGap         : 6 px  (jarak label di atas kolom ke kotak input)
/// - fieldGap         : 16 px (jarak antar kolom input)
/// - sectionGap       : 20 px (jarak subjudul ke form & form ke tombol utama)
/// - inputHeight      : 48 px (tinggi kolom input & pilihan gender; >= 48px tap target)
/// - buttonHeight     : 48 px (tinggi tombol CTA utama/outline; >= 48px tap target)
/// - minTapTarget     : 48 px (standar minimum area sentuh aksesibilitas)
class AppSpacing {
  const AppSpacing._();

  // Skala dasar
  static const double xxs = 4;
  static const double segmentPadding = 3;
  static const double labelGap = 6;
  static const double xs = 8;
  static const double sm = 12;
  static const double inputVertical = 12;
  static const double inputHorizontal = 14;
  static const double fieldGapCompact = 14;
  static const double md = 16;
  static const double iconSm = 16;
  static const double fieldGap = 16;
  static const double iconMd = 18;
  static const double lg = 20;
  static const double sectionGap = 20;
  static const double xl = 24;
  static const double screenHorizontal = 24;
  static const double xxl = 32;

  // Dimensi elemen interaktif (aksesibilitas >= 48 px)
  static const double inputHeight = 48;
  static const double buttonHeight = 48;
  static const double minTapTarget = 48;

  // Alias radius lama agar layar lain tetap kompatibel
  static const double radiusSm = AppRadius.sm;
  static const double radiusMd = AppRadius.md;
  static const double radiusLg = AppRadius.lg;
  static const double radiusXl = 20;
  static const double radiusPill = AppRadius.pill;

  static const EdgeInsets pagePadding = EdgeInsets.symmetric(
    horizontal: screenHorizontal,
    vertical: md,
  );

  static const EdgeInsets authPagePadding = EdgeInsets.fromLTRB(
    screenHorizontal,
    sm,
    screenHorizontal,
    xl,
  );

  static const EdgeInsets cardPadding = EdgeInsets.all(lg);

  static List<BoxShadow> get segmentActiveShadow => [
        BoxShadow(
          color: const Color(0xFF0F172A).withValues(alpha: 0.06),
          blurRadius: 4,
          offset: const Offset(0, 1),
        ),
      ];

  static List<BoxShadow> get floatingCardShadow => [
        BoxShadow(
          color: const Color(0xFF0F172A).withValues(alpha: 0.09),
          blurRadius: 24,
          offset: const Offset(0, 10),
          spreadRadius: -1,
        ),
        BoxShadow(
          color: const Color(0xFF0F172A).withValues(alpha: 0.03),
          blurRadius: 6,
          offset: const Offset(0, 2),
        ),
      ];

  static List<BoxShadow> get pillButtonShadow => [
        BoxShadow(
          color: const Color(0xFF0F766E).withValues(alpha: 0.28),
          blurRadius: 10,
          offset: const Offset(0, 4),
          spreadRadius: -2,
        ),
      ];

  static List<BoxShadow> get softCardShadow => [
        BoxShadow(
          color: const Color(0xFF0F172A).withValues(alpha: 0.05),
          blurRadius: 20,
          offset: const Offset(0, 8),
          spreadRadius: -4,
        ),
        BoxShadow(
          color: const Color(0xFF0F766E).withValues(alpha: 0.03),
          blurRadius: 6,
          offset: const Offset(0, 2),
        ),
      ];

  static List<BoxShadow> get elevatedShadow => [
        BoxShadow(
          color: const Color(0xFF0F766E).withValues(alpha: 0.18),
          blurRadius: 24,
          offset: const Offset(0, 12),
          spreadRadius: -6,
        ),
      ];

  static const Duration animFast = Duration(milliseconds: 180);
  static const Duration animNormal = Duration(milliseconds: 280);
  static const Duration animSlow = Duration(milliseconds: 420);
}
