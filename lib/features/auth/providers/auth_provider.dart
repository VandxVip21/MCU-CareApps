import 'package:flutter/foundation.dart';

import '../../../core/config/app_config.dart';
import '../data/auth_repository.dart';
import '../models/auth_exceptions.dart';
import '../models/auth_session.dart';
import '../models/patient_profile.dart';
import '../utils/pin_validator.dart';

/// State management autentikasi MCU-Care berbasis abstraksi [AuthRepository].
class AuthProvider extends ChangeNotifier {
  AuthProvider({required this.repository});

  final AuthRepository repository;

  AuthSession? _session;
  bool _isInitialized = false;
  bool _isLoading = false;
  String? _pendingOtpPhone;
  OtpPurpose? _pendingOtpPurpose;
  String? _pendingFacilityId;
  bool _isRecoveryVerified = false;
  String? _pendingLoginMessage;

  AuthSession? get session => _session;
  PatientProfile? get currentPatient => _session?.patient;
  bool get isInitialized => _isInitialized;
  bool get isAuthenticated => _session != null;
  bool get isLoading => _isLoading;
  String? get pendingOtpPhone => _pendingOtpPhone;
  OtpPurpose? get pendingOtpPurpose => _pendingOtpPurpose;
  bool get isRecoveryVerified => _isRecoveryVerified;

  /// Mengambil dan menghapus pesan satu kali yang perlu tampil di `/login`
  /// (mis. `"Akun telah dihapus"` setelah penghapusan akun).
  String? consumePendingLoginMessage() {
    final msg = _pendingLoginMessage;
    _pendingLoginMessage = null;
    return msg;
  }

  String get maskedOtpPhone =>
      _pendingOtpPhone != null ? PinValidator.maskWhatsapp(_pendingOtpPhone!) : '';

  /// Memuat sesi pasien tersimpan saat bootstrap Splash.
  Future<void> loadSavedSession() async {
    if (_isInitialized) return;
    _isLoading = true;
    notifyListeners();

    try {
      _session = await repository.getSavedSession();
    } finally {
      _isLoading = false;
      _isInitialized = true;
      notifyListeners();
    }
  }

  /// Masuk dengan NIK / Nomor WhatsApp dan PIN 6 digit.
  /// Melempar [InvalidCredentialsException] atau [AccountLockedException].
  Future<AuthSession> login({
    required String facilityId,
    required String identifier,
    required String pin,
  }) async {
    _isLoading = true;
    notifyListeners();

    try {
      final result = await repository.login(
        facilityId: facilityId,
        identifier: identifier,
        pin: pin,
      );
      _session = result;
      _clearOtpState();
      return result;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Mendaftarkan pasien baru dan mengirim OTP registrasi ke WhatsApp.
  /// Melempar [DuplicateAccountException] bila NIK/WA sudah terdaftar.
  Future<void> registerAndRequestOtp({
    required String facilityId,
    required String name,
    required String nik,
    required DateTime dob,
    required Gender gender,
    required String phone,
    required String pin,
    required bool agreedTerms,
    required bool agreedPrivacy,
  }) async {
    _isLoading = true;
    notifyListeners();

    try {
      final profile = await repository.register(
        facilityId: facilityId,
        name: name,
        nik: nik,
        dob: dob,
        gender: gender,
        phone: phone,
        pin: pin,
        agreedTerms: agreedTerms,
        agreedPrivacy: agreedPrivacy,
        consentVersion: AppConfig.consentVersion,
      );

      final normalizedPhone = await repository.requestOtp(
        facilityId: facilityId,
        phone: profile.phone,
        purpose: OtpPurpose.register,
      );

      _pendingFacilityId = facilityId;
      _pendingOtpPhone = normalizedPhone;
      _pendingOtpPurpose = OtpPurpose.register;
      _isRecoveryVerified = false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Mengirim OTP untuk pemulihan PIN (Lupa PIN).
  Future<void> requestRecoveryOtp({
    required String facilityId,
    required String identifier,
  }) async {
    _isLoading = true;
    notifyListeners();

    try {
      final targetPhone = await repository.requestOtp(
        facilityId: facilityId,
        phone: identifier,
        purpose: OtpPurpose.recovery,
      );
      _pendingFacilityId = facilityId;
      _pendingOtpPhone = targetPhone;
      _pendingOtpPurpose = OtpPurpose.recovery;
      _isRecoveryVerified = false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Mengirim ulang kode OTP untuk sesi OTP yang sedang aktif.
  Future<void> resendOtp() async {
    final facilityId = _pendingFacilityId;
    final phone = _pendingOtpPhone;
    final purpose = _pendingOtpPurpose;
    if (facilityId == null || phone == null || purpose == null) return;

    _isLoading = true;
    notifyListeners();
    try {
      await repository.requestOtp(
        facilityId: facilityId,
        phone: phone,
        purpose: purpose,
      );
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Memverifikasi kode OTP 6 digit.
  /// Mengembalikan [OtpPurpose] yang berhasil diverifikasi.
  Future<OtpPurpose> verifyOtp(String code) async {
    final facilityId = _pendingFacilityId;
    final phone = _pendingOtpPhone;
    final purpose = _pendingOtpPurpose;
    if (facilityId == null || phone == null || purpose == null) {
      throw StateError('Tidak ada permintaan OTP aktif.');
    }

    _isLoading = true;
    notifyListeners();

    try {
      final result = await repository.verifyOtp(
        facilityId: facilityId,
        phone: phone,
        code: code,
        purpose: purpose,
      );
      if (purpose == OtpPurpose.register && result != null) {
        _session = result;
        _clearOtpState();
      } else if (purpose == OtpPurpose.recovery) {
        _isRecoveryVerified = true;
      }
      return purpose;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Menyimpan PIN baru setelah OTP recovery berhasil.
  Future<void> resetPin(String newPin) async {
    final facilityId = _pendingFacilityId;
    final phone = _pendingOtpPhone;
    if (facilityId == null || phone == null || !_isRecoveryVerified) {
      throw StateError('Sesi reset PIN tidak valid.');
    }

    _isLoading = true;
    notifyListeners();

    try {
      await repository.resetPin(
        facilityId: facilityId,
        phone: phone,
        newPin: newPin,
      );
      _clearOtpState();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  void _clearOtpState() {
    _pendingFacilityId = null;
    _pendingOtpPhone = null;
    _pendingOtpPurpose = null;
    _isRecoveryVerified = false;
  }

  /// Mengubah PIN pasien yang sedang masuk.
  /// Melempar [WrongPinException], [AccountLockedException], [WeakPinException],
  /// atau [SamePinException].
  Future<void> changePin({
    required String currentPin,
    required String newPin,
  }) async {
    final activeSession = _session;
    if (activeSession == null) {
      throw const InvalidCredentialsException();
    }

    await repository.changePin(
      facilityId: activeSession.facilityId,
      patientId: activeSession.patient.id,
      currentPin: currentPin,
      newPin: newPin,
    );
  }

  /// Menghapus & menganonimkan akun pasien aktif.
  /// Ditolak dengan [ActiveBookingBlockingDeletionException] bila masih ada
  /// booking yang memblokir (`booked`, `checked_in`, `in_progress`, `awaiting_validation`).
  Future<void> deleteAccount({
    required String pin,
    required bool hasBlockingBooking,
    Future<void> Function()? onClearLocalUserData,
  }) async {
    final activeSession = _session;
    if (activeSession == null) {
      throw const InvalidCredentialsException();
    }
    if (hasBlockingBooking) {
      throw const ActiveBookingBlockingDeletionException();
    }

    _isLoading = true;
    notifyListeners();

    try {
      await repository.deleteAccount(
        facilityId: activeSession.facilityId,
        patientId: activeSession.patient.id,
        pin: pin,
      );
      if (onClearLocalUserData != null) {
        await onClearLocalUserData();
      }
      _session = null;
      _clearOtpState();
      _pendingLoginMessage = 'Akun telah dihapus';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Keluar sesi pasien dan menghapus token sesi lokal.
  Future<void> logout() async {
    _isLoading = true;
    notifyListeners();

    try {
      await repository.logout();
      _session = null;
      _clearOtpState();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }
}
