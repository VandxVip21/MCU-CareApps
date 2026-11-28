import '../models/auth_session.dart';
import '../models/patient_profile.dart';

/// Kontrak repository autentikasi pasien MCU-Care.
abstract class AuthRepository {
  /// Masuk menggunakan NIK (16 digit) atau Nomor WhatsApp + PIN 6 digit.
  Future<AuthSession> login({
    required String facilityId,
    required String identifier,
    required String pin,
  });

  /// Mendaftarkan pasien baru pada [facilityId] dan mencatat persetujuan S&K.
  /// Akun menjadi aktif setelah verifikasi OTP berhasil.
  Future<PatientProfile> register({
    required String facilityId,
    required String name,
    required String nik,
    required DateTime dob,
    required Gender gender,
    required String phone,
    required String pin,
    required bool agreedTerms,
    required bool agreedPrivacy,
    String consentVersion = '1.0',
  });

  /// Mengirim kode OTP 6 digit ke WhatsApp untuk [purpose].
  /// Mengembalikan nomor WhatsApp ternormalisasi yang menjadi tujuan OTP.
  Future<String> requestOtp({
    required String facilityId,
    required String phone,
    required OtpPurpose purpose,
  });

  /// Memverifikasi kode OTP 6 digit.
  /// - [OtpPurpose.register]: mengaktifkan akun, menyimpan sesi, mengembalikan [AuthSession].
  /// - [OtpPurpose.recovery]: mengizinkan [resetPin], mengembalikan `null`.
  Future<AuthSession?> verifyOtp({
    required String facilityId,
    required String phone,
    required String code,
    required OtpPurpose purpose,
  });

  /// Menyimpan PIN baru setelah verifikasi OTP recovery berhasil.
  Future<void> resetPin({
    required String facilityId,
    required String phone,
    required String newPin,
  });

  /// Mengubah PIN pasien yang sedang masuk.
  /// - [currentPin] salah -> [WrongPinException] (dihitung ke batas kunci akun;
  ///   5x salah -> [AccountLockedException]).
  /// - [newPin] lemah -> [WeakPinException].
  /// - [newPin] sama dengan PIN lama -> [SamePinException].
  Future<void> changePin({
    required String facilityId,
    required String patientId,
    required String currentPin,
    required String newPin,
  });

  /// Menutup dan menganonimkan akun pasien (ERD H.5: `deleted_at`).
  /// - [pin] salah -> [WrongPinException] (dihitung ke batas kunci akun;
  ///   5x salah -> [AccountLockedException]).
  /// - Rekam hasil MCU tetap mengikuti masa simpan klinik.
  /// - NIK & nomor dilepas agar dapat didaftarkan kembali sebagai akun baru.
  // Rilis Play Store juga mewajibkan jalur permintaan hapus akun lewat web;
  // disiapkan di tahap backend.
  Future<void> deleteAccount({
    required String facilityId,
    required String patientId,
    required String pin,
  });

  /// Membaca sesi tersimpan (hanya token sesi & profil, tidak pernah PIN).
  Future<AuthSession?> getSavedSession();

  /// Menghapus token sesi aktif dari perangkat.
  Future<void> logout();
}
