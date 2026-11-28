import 'package:flutter/foundation.dart';

/// Konfigurasi White-Label untuk aplikasi MCU-Care.
///
/// Seluruh identitas Rumah Sakit / Klinik rekanan terpusat di kelas ini agar
/// proses rebranding (white-label) maupun penyesuaian endpoint REST API
/// Web Dashboard cukup diubah dari satu lokasi.
class AppBranding {
  const AppBranding._();

  /// Nama aplikasi utama yang tampil di UI.
  static const String appName = 'MCU-Care';

  /// Tagline layanan Medical Check-Up.
  static const String appTagline = 'Smart Medical Check-Up Experience';

  /// Nama Rumah Sakit / Klinik mitra (ganti sesuai klien white-label).
  static const String facilityName = 'RS Sentra Medika Nusantara';

  /// Nama singkat fasilitas untuk header / e-tiket.
  static const String facilityShortName = 'Sentra Medika';

  /// Nama tampilan uppercase di bawah logo header RS/Klinik (White-Label).
  static const String facilityLogoTitle = 'MCU-CARE CLINIC';

  /// Path asset logo RS/Klinik opsional (misal: 'assets/logo_rs.png').
  /// Jika null, HospitalLogoHeader menampilkan ikon medis vektor modern.
  static const String? logoAssetPath = null;

  /// Alamat fasilitas untuk ditampilkan pada E-Tiket boarding pass.
  static const String facilityAddress =
      'Jl. Kesehatan Raya No. 88, Jakarta Selatan';

  /// Nomor layanan pelanggan / WhatsApp CS RS/Klinik.
  static const String supportWhatsApp = '+62 811-2233-4455';

  static const String _envApiBaseUrl = String.fromEnvironment(
    'MCU_API_BASE_URL',
    defaultValue: '',
  );

  /// Base URL REST API Web Dashboard RS/Klinik (siap diganti via --dart-define).
  /// - Web (HTTPS Cloudflare Pages): memakai endpoint HTTPS Cloudflare Tunnel.
  /// - Android/Desktop lokal: memakai `http://127.0.0.1:8000/api/v1` (via `adb reverse`).
  static String get apiBaseUrl {
    if (_envApiBaseUrl.isNotEmpty) return _envApiBaseUrl;
    if (kIsWeb) {
      return 'https://frankfurt-toward-focusing-frequently.trycloudflare.com/api/v1';
    }
    return 'http://127.0.0.1:8000/api/v1';
  }

  /// Flag untuk beralih antara mock repository (tahap pengembangan) dan REST API.
  static const bool useMockData = bool.fromEnvironment(
    'MCU_USE_MOCK',
    defaultValue: false,
  );
}
