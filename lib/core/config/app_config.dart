/// Konfigurasi runtime & feature flags aplikasi MCU-Care.
class AppConfig {
  const AppConfig._();

  /// Saklar global untuk memakai MockRepository vs REST API backend.
  /// Default `false` agar langsung terhubung ke backend Laravel MCU-Care.
  /// Gunakan `--dart-define=MCU_USE_MOCK=true` untuk kembali ke mode mock.
  static const bool useMockData = bool.fromEnvironment(
    'MCU_USE_MOCK',
    defaultValue: false,
  );

  /// Pemindai QR kode klinik (belum diimplementasikan pada Tahap F1).
  static const bool enableQrScan = false;

  /// Menampilkan bantuan akun demo di layar Masuk (hanya efektif saat kDebugMode).
  static const bool showDemoAccount = false;

  /// Versi dokumen Syarat & Ketentuan serta Kebijakan Privasi saat pendaftaran.
  static const String consentVersion = '1.0';

  /// Batas waktu minimum (dalam jam) sebelum jadwal sesi untuk pembatalan booking.
  /// Nilai `0` berarti tanpa batas waktu pembatalan.
  /// CATATAN: Batas waktu pembatalan adalah kebijakan klinik, belum diputuskan.
  static const int cancelCutoffHours = 0;

  /// Base URL halaman verifikasi keaslian dokumen PDF hasil MCU.
  /// GANTI dengan domain verifikasi klinik saat backend siap.
  static const String verifyBaseUrl = 'https://verifikasi.example.invalid/v';

  /// Menampilkan pintasan Alat Pengembang di layar Profil pada build debug.
  /// Dapat dimatikan saat perekaman demo melalui `--dart-define=MCU_SHOW_DEV_TOOLS=false`.
  static const bool showDevToolsInProfile = bool.fromEnvironment(
    'MCU_SHOW_DEV_TOOLS',
    defaultValue: true,
  );

  /// Mode demo untuk demonstrasi klien pada build rilis web.
  /// Aktifkan saat build dengan `--dart-define=DEMO_MODE=true`.
  static const bool isDemoMode = bool.fromEnvironment(
    'DEMO_MODE',
    defaultValue: false,
  );
}
