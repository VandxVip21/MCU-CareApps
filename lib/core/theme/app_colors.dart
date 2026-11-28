import 'package:material_ui/material_ui.dart';

/// Palet warna terpusat MCU-Care (White-Label Ready).
///
/// Diukur dari gambar referensi Figma (Frame 1 "Log In" & Frame 2 "Sign up")
/// dengan penyesuaian warna biru aksen referensi -> Teal Medis (`#0F766E`):
/// - primary       : #0F766E (tombol utama, tautan, border fokus, segmen aktif)
/// - primarySoft   : #F0FDFA (latar lembut pilihan gender aktif / highlight)
/// - background    : #FFFFFF (latar halaman bersih sesuai kedua frame referensi)
/// - surface       : #FFFFFF (latar kartu, input, segmen aktif)
/// - surfaceMuted  : #F1F5F9 (latar track AuthSegmentTabs & status disabled)
/// - textPrimary   : #0F172A (judul 28px & isi input 14px)
/// - textSecondary : #475569 (subjudul, label, footer kontak CS - kontras AA)
/// - textHint      : #94A3B8 (placeholder input & ikon sekunder)
/// - border        : #E2E8F0 (garis tepi 1px input & kotak gender default)
/// - error         : #DC2626 (pesan validasi & border error - kontras AA)
/// - success       : #047857 (teks status berhasil - kontras AA)
class AppColors {
  const AppColors._();

  // ---------------------------------------------------------------------------
  // Token Inti (Tahap F1)
  // ---------------------------------------------------------------------------
  static const Color primary = Color(0xFF0F766E);
  static const Color primarySoft = Color(0xFFF0FDFA);
  static const Color background = Color(0xFFFFFFFF);
  static const Color surface = Color(0xFFFFFFFF);
  static const Color surfaceSoft = Color(0xFFF8FAFC);
  static const Color surfaceMuted = Color(0xFFF1F5F9);

  static const Color textPrimary = Color(0xFF0F172A);
  static const Color textSecondary = Color(0xFF475569);
  static const Color textStrike = Color(0xFF64748B);
  static const Color textHint = Color(0xFF94A3B8);
  static const Color textOnPrimary = Color(0xFFFFFFFF);

  static const Color border = Color(0xFFE2E8F0);
  static const Color divider = Color(0xFFEDF2F7);

  static const Color error = Color(0xFFDC2626);
  static const Color errorSoft = Color(0xFFFEF2F2);
  static const Color success = Color(0xFF10B981);
  static const Color successSoft = Color(0xFFD1FAE5);
  static const Color successText = Color(0xFF047857);

  /// Helper menghitung warna latar lembut dari warna primer klinik dinamis.
  static Color softFromPrimary(Color basePrimary) =>
      Color.lerp(Colors.white, basePrimary, 0.08) ?? primarySoft;

  static Color containerFromPrimary(Color basePrimary) =>
      Color.lerp(Colors.white, basePrimary, 0.16) ?? const Color(0xFFCCFBF1);

  // ---------------------------------------------------------------------------
  // Alias Token Lama (kompatibilitas layar lain)
  // ---------------------------------------------------------------------------
  static const Color deepTeal = Color(0xFF0B4F4A);
  static const Color primaryDark = Color(0xFF0B4F4A);
  static const Color primaryLight = Color(0xFF14B8A6);
  static const Color primarySurface = primarySoft;

  static const Color accent = Color(0xFF2563EB);
  static const Color accentDark = Color(0xFF1D4ED8);
  static const Color accentLight = Color(0xFF60A5FA);
  static const Color accentSoft = Color(0xFFDBEAFE);

  static const Color surfaceVariant = surfaceMuted;
  static const Color textLabel = Color(0xFF334155);
  static const Color textMuted = Color(0xFF64748B);

  static const Color statusNormal = success;
  static const Color statusNormalSoft = successSoft;
  static const Color statusNormalText = successText;

  static const Color statusWarning = Color(0xFFF59E0B);
  static const Color statusWarningSoft = Color(0xFFFEF3C7);
  static const Color statusWarningText = Color(0xFFB45309);

  static const Color statusDanger = Color(0xFFEF4444);
  static const Color statusDangerSoft = Color(0xFFFEE2E2);
  static const Color statusDangerText = Color(0xFFB91C1C);

  static const Color statusInfo = accent;
  static const Color statusInfoSoft = accentSoft;
  static const Color statusInfoText = accentDark;

  static const LinearGradient primaryGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF0F766E), Color(0xFF0D9488)],
  );

  static const LinearGradient softSurfaceGradient = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [Color(0xFFF0FDFA), Color(0xFFF8FAFC)],
  );
}
