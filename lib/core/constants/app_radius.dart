import 'package:material_ui/material_ui.dart';

/// Skala corner radius terpusat MCU-Care.
///
/// Diukur dari gambar referensi Figma (Frame 1 "Log In" & Frame 2 "Sign up"):
/// - sm   (6 px)  : checkbox, segmen aktif di dalam AuthSegmentTabs
/// - md   (8 px)  : kolom input, tombol utama/outline, kotak pilihan gender,
///                  kotak OTP, track luar AuthSegmentTabs, tombol panah kartu
/// - lg   (12 px) : search bar, AppChip, snackbar, banner pesan
/// - card (16 px) : CategoryTile, kotak ikon pada PackageCard
/// - xl   (20 px) : kartu melayang Home/Detail/Booking (PackageCard, StatTrio)
/// - pill (999px) : badge / chip penuh, pill "Lihat semua", avatar bulat
class AppRadius {
  const AppRadius._();

  static const double sm = 6;
  static const double md = 8;
  static const double lg = 12;
  static const double card = 16;
  static const double xl = 20;
  static const double pill = 999;

  static const BorderRadius smAll = BorderRadius.all(Radius.circular(sm));
  static const BorderRadius mdAll = BorderRadius.all(Radius.circular(md));
  static const BorderRadius lgAll = BorderRadius.all(Radius.circular(lg));
  static const BorderRadius cardAll = BorderRadius.all(Radius.circular(card));
  static const BorderRadius xlAll = BorderRadius.all(Radius.circular(xl));
  static const BorderRadius pillAll = BorderRadius.all(Radius.circular(pill));
}
