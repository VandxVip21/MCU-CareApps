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

  /// Base URL REST API Web Dashboard RS/Klinik (siap diganti via --dart-define).
  static const String apiBaseUrl = String.fromEnvironment(
    'MCU_API_BASE_URL',
    defaultValue: 'https://api.mcucare-clinic.example.com/v1',
  );

  /// Flag untuk beralih antara mock repository (tahap pengembangan) dan REST API.
  static const bool useMockData = bool.fromEnvironment(
    'MCU_USE_MOCK',
    defaultValue: true,
  );
}
