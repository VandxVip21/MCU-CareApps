import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';

import 'app_colors.dart';

/// Skala tipografi terpusat MCU-Care berbasis `GoogleFonts.inter`.
///
/// Diukur dari gambar referensi Figma (Frame 1 "Log In" & Frame 2 "Sign up")
/// dengan batas ukuran minimum: label >= 12 px, isi/body >= 14 px:
/// - display : 28 px Bold      (judul utama halaman)
/// - title   : 18 px SemiBold  (judul section / dokumen legal)
/// - body    : 14 px Regular   (isi teks, subjudul, nilai input)
/// - label   : 12 px Medium    (label di atas kolom input, nama klinik atas)
/// - caption : 12 px Regular   (pesan error, footer kontak CS, catatan)
/// - button  : 15 px SemiBold  (teks tombol utama & outline)
/// - code    : 14 px SemiBold  (kode booking dengan letterSpacing 0.4 + tabular)
/// - number  : angka proporsional ber-tabular figures (harga, jam, no. antrean)
class AppTypography {
  const AppTypography._();

  static const List<FontFeature> _tabularFeatures = [
    FontFeature.tabularFigures(),
  ];

  static TextStyle display({Color? color}) => GoogleFonts.inter(
        fontSize: 28,
        fontWeight: FontWeight.w700,
        color: color ?? AppColors.textPrimary,
        height: 1.2,
        letterSpacing: -0.6,
      );

  /// Sapaan dua bobot pada Home ("Halo, " Bold + "Nama" Regular).
  static TextStyle greeting({
    Color? color,
    FontWeight fontWeight = FontWeight.w700,
  }) =>
      GoogleFonts.inter(
        fontSize: 22,
        fontWeight: fontWeight,
        color: color ?? AppColors.textPrimary,
        height: 1.25,
        letterSpacing: -0.4,
      );

  /// Judul seksi Home ("Kategori", "Paket Populer").
  static TextStyle sectionTitle({Color? color}) => GoogleFonts.inter(
        fontSize: 20,
        fontWeight: FontWeight.w700,
        color: color ?? AppColors.textPrimary,
        height: 1.25,
        letterSpacing: -0.3,
      );

  static TextStyle title({Color? color}) => GoogleFonts.inter(
        fontSize: 18,
        fontWeight: FontWeight.w600,
        color: color ?? AppColors.textPrimary,
        height: 1.3,
        letterSpacing: -0.2,
      );

  static TextStyle body({
    Color? color,
    FontWeight fontWeight = FontWeight.w400,
  }) =>
      GoogleFonts.inter(
        fontSize: 14,
        fontWeight: fontWeight,
        color: color ?? AppColors.textPrimary,
        height: 1.45,
      );

  static TextStyle label({
    Color? color,
    FontWeight fontWeight = FontWeight.w500,
  }) =>
      GoogleFonts.inter(
        fontSize: 12,
        fontWeight: fontWeight,
        color: color ?? AppColors.textLabel,
        height: 1.35,
      );

  static TextStyle caption({
    Color? color,
    FontWeight fontWeight = FontWeight.w400,
  }) =>
      GoogleFonts.inter(
        fontSize: 12,
        fontWeight: fontWeight,
        color: color ?? AppColors.textSecondary,
        height: 1.4,
      );

  static TextStyle button({Color? color}) => GoogleFonts.inter(
        fontSize: 15,
        fontWeight: FontWeight.w600,
        color: color ?? AppColors.textOnPrimary,
        height: 1.2,
      );

  /// Gaya kode booking (keluarga font utama Inter, bukan monospace, tabular figures).
  static TextStyle code({Color? color}) => GoogleFonts.inter(
        fontSize: 14,
        fontWeight: FontWeight.w600,
        color: color ?? AppColors.textPrimary,
        height: 1.3,
        letterSpacing: 0.4,
        fontFeatures: _tabularFeatures,
      );

  /// Gaya angka dengan tabular figures untuk harga, jam, NIK tersamarkan, dan no. antrean.
  static TextStyle number({
    double fontSize = 14,
    FontWeight fontWeight = FontWeight.w600,
    Color? color,
    double? height,
    double? letterSpacing,
  }) =>
      GoogleFonts.inter(
        fontSize: fontSize,
        fontWeight: fontWeight,
        color: color ?? AppColors.textPrimary,
        height: height ?? 1.4,
        letterSpacing: letterSpacing,
        fontFeatures: _tabularFeatures,
      );
}
