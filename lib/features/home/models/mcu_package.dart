import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

/// Kategori katalog paket Medical Check-Up.
enum PackageCategory {
  basic('basic', 'Basic', LucideIcons.stethoscope),
  executive('executive', 'Executive', LucideIcons.heartPulse),
  praNikah('pra-nikah', 'Pra-Nikah', LucideIcons.shieldCheck),
  korporat('korporat', 'Korporat', LucideIcons.briefcaseMedical);

  const PackageCategory(this.slug, this.label, this.icon);

  final String slug;
  final String label;
  final IconData icon;

  static PackageCategory? fromSlug(String? value) {
    final normalized = (value ?? '').trim().toLowerCase();
    for (final cat in values) {
      if (cat.slug == normalized || cat.name.toLowerCase() == normalized) {
        return cat;
      }
    }
    return null;
  }
}

/// Kelompok pemeriksaan per pos MCU berurutan.
// BELUM ADA DI ERD: perlu tabel package_station_items saat backend.
class PackageStationGroup {
  const PackageStationGroup({
    required this.order,
    required this.stationName,
    required this.items,
  });

  final int order;
  final String stationName;

  // BELUM ADA DI ERD: perlu tabel package_station_items saat backend.
  final List<String> items;
}

/// Item daftar persiapan pasien sebelum datang ke klinik.
// =============================================================================
// TEKS CONTOH. Isi persiapan nyata ditentukan dan diverifikasi oleh
// klinik/dokter. BELUM ADA DI ERD: perlu tabel package_preparations saat backend.
// =============================================================================
class PreparationItem {
  const PreparationItem({
    required this.id,
    required this.text,
    required this.sortOrder,
  });

  final String id;
  final String text;
  final int sortOrder;
}

/// Model paket Medical Check-Up.
class McuPackage {
  const McuPackage({
    required this.id,
    required this.facilityId,
    required this.name,
    required this.category,
    required this.subtitle,
    required this.description,
    required this.price,
    this.originalPrice,
    required this.durationLabel,
    required this.fastingLabel,
    required this.fastingHours,
    required this.isPopular,
    required this.stations,
  });

  final String id;
  final String facilityId;
  final String name;
  final PackageCategory category;
  final String subtitle;
  final String description;
  final int price;
  final int? originalPrice;
  final String durationLabel;
  final String fastingLabel;

  /// Durasi puasa dalam jam (memakai batas atas rentang, misal `10–12 Jam` -> `12`).
  /// Nilai `0` berarti tidak perlu puasa.
  final int fastingHours;
  final bool isPopular;

  // BELUM ADA DI ERD: perlu tabel package_station_items saat backend.
  final List<PackageStationGroup> stations;

  int get stationCount => stations.length;
  IconData get icon => category.icon;
}
