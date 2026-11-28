import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/config/app_config.dart';
import '../models/auth_exceptions.dart';
import '../models/auth_session.dart';
import '../models/patient_profile.dart';
import '../utils/pin_validator.dart';
import 'auth_repository.dart';

class _MockAccountRecord {
  _MockAccountRecord({
    required this.facilityId,
    required this.profile,
    required this.pin,
    required this.consent,
    this.isVerified = true,
  });

  final String facilityId;
  PatientProfile profile;
  String pin;
  final ConsentRecord consent;
  bool isVerified;
  int failedPinAttempts = 0;
  DateTime? lockedUntil;
  DateTime? deletedAt;

  bool get isDeleted => deletedAt != null;
}

class _OtpChallenge {
  _OtpChallenge({
    required this.facilityId,
    required this.phone,
    required this.purpose,
  });

  final String facilityId;
  final String phone;
  final OtpPurpose purpose;
  int attempts = 0;
  bool verified = false;
}

/// Implementasi mock [AuthRepository] yang meniru aturan bisnis produksi:
/// - 5x PIN salah -> [AccountLockedException] (kunci 15 menit)
/// - NIK atau WhatsApp duplikat di klinik sama -> [DuplicateAccountException]
/// - OTP benar = `123456`; salah -> [InvalidOtpException], maks 5 percobaan
/// - PIN tidak pernah disimpan di [SharedPreferences], hanya token sesi
/// - Mencatat persetujuan (`terms`, `privacy`, versi `"1.0"`)
class MockAuthRepository implements AuthRepository {
  MockAuthRepository({
    this.simulatedDelay = const Duration(milliseconds: 250),
    DateTime Function()? clock,
  }) : _clock = clock ?? DateTime.now {
    _seedDemoAccount();
  }

  final Duration simulatedDelay;
  final DateTime Function() _clock;

  static const String _sessionKey = 'mcu_care_auth_session_v1';
  static const String _validOtpCode = '123456';
  static const int _maxPinAttempts = 5;
  static const int _maxOtpAttempts = 5;
  static const Duration _lockDuration = Duration(minutes: 15);

  final List<_MockAccountRecord> _accounts = [];
  final Map<String, _OtpChallenge> _otpChallenges = {};

  void _seedDemoAccount() {
    // DATA CONTOH
    _accounts.add(
      _MockAccountRecord(
        facilityId: 'fac-sentra-01',
        profile: PatientProfile(
          id: 'pat-contoh-001',
          name: 'Budi Pratama',
          nik: '3279011508920004',
          dob: DateTime(1992, 8, 15),
          gender: Gender.M,
          phone: '081234567890',
        ),
        pin: '246810',
        consent: ConsentRecord(
          terms: true,
          privacy: true,
          version: AppConfig.consentVersion,
          acceptedAt: DateTime(2026, 1, 1),
        ),
        isVerified: true,
      ),
    );
  }

  static String normalizeDigits(String input) =>
      input.replaceAll(RegExp(r'\D'), '');

  static String normalizePhone(String input) {
    final digits = normalizeDigits(input);
    if (digits.startsWith('62') && digits.length >= 10) {
      return '0${digits.substring(2)}';
    }
    if (digits.startsWith('8') && digits.length >= 9) {
      return '0$digits';
    }
    return digits;
  }

  String _otpKey(String facilityId, String phone, OtpPurpose purpose) =>
      '$facilityId|${normalizePhone(phone)}|${purpose.name}';

  _MockAccountRecord? _findAccount(String facilityId, String identifier) {
    final digits = normalizeDigits(identifier);
    final normalizedPhone = normalizePhone(identifier);
    for (final account in _accounts) {
      if (account.facilityId != facilityId) continue;
      if (!account.isVerified || account.isDeleted) continue;
      final nikMatch =
          digits.isNotEmpty && normalizeDigits(account.profile.nik) == digits;
      final phoneMatch = normalizedPhone.isNotEmpty &&
          normalizePhone(account.profile.phone) == normalizedPhone;
      if (nikMatch || phoneMatch) {
        return account;
      }
    }
    return null;
  }

  _MockAccountRecord? _findActiveAccountById(
    String facilityId,
    String patientId,
  ) {
    for (final account in _accounts) {
      if (account.facilityId != facilityId) continue;
      if (!account.isVerified || account.isDeleted) continue;
      if (account.profile.id == patientId) return account;
    }
    return null;
  }

  void _checkLockout(_MockAccountRecord account, DateTime now) {
    if (account.lockedUntil != null) {
      if (now.isBefore(account.lockedUntil!)) {
        throw AccountLockedException(unlockAt: account.lockedUntil!);
      } else {
        account.lockedUntil = null;
        account.failedPinAttempts = 0;
      }
    }
  }

  Never _recordFailedPinAttempt(
    _MockAccountRecord account,
    DateTime now, {
    required Exception nonLockException,
  }) {
    account.failedPinAttempts += 1;
    if (account.failedPinAttempts >= _maxPinAttempts) {
      account.lockedUntil = now.add(_lockDuration);
      account.failedPinAttempts = 0;
      throw AccountLockedException(unlockAt: account.lockedUntil!);
    }
    throw nonLockException;
  }

  Future<void> _delay() async {
    if (simulatedDelay > Duration.zero) {
      await Future<void>.delayed(simulatedDelay);
    }
  }

  @override
  Future<AuthSession> login({
    required String facilityId,
    required String identifier,
    required String pin,
  }) async {
    await _delay();

    final now = _clock();
    final account = _findAccount(facilityId, identifier);
    if (account == null) {
      throw const InvalidCredentialsException();
    }

    if (account.lockedUntil != null) {
      if (now.isBefore(account.lockedUntil!)) {
        throw AccountLockedException(unlockAt: account.lockedUntil!);
      } else {
        account.lockedUntil = null;
        account.failedPinAttempts = 0;
      }
    }

    if (account.pin != pin.trim()) {
      account.failedPinAttempts += 1;
      if (account.failedPinAttempts >= _maxPinAttempts) {
        account.lockedUntil = now.add(_lockDuration);
        account.failedPinAttempts = 0;
        throw AccountLockedException(unlockAt: account.lockedUntil!);
      }
      throw const InvalidCredentialsException();
    }

    account.failedPinAttempts = 0;
    account.lockedUntil = null;

    final session = AuthSession(
      token: 'tok_${account.profile.id}_${now.millisecondsSinceEpoch}',
      facilityId: facilityId,
      patient: account.profile,
    );
    await _persistSession(session);
    return session;
  }

  @override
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
    String consentVersion = AppConfig.consentVersion,
  }) async {
    await _delay();

    final cleanNik = normalizeDigits(nik);
    final cleanPhone = normalizePhone(phone);

    // Periksa duplikasi NIK / WhatsApp pada klinik yang sama (hanya akun aktif & terverifikasi).
    for (final existing in _accounts) {
      if (existing.facilityId != facilityId ||
          !existing.isVerified ||
          existing.isDeleted) {
        continue;
      }
      if (normalizeDigits(existing.profile.nik) == cleanNik) {
        throw const DuplicateAccountException(
          field: DuplicateField.nik,
          message: 'NIK sudah terdaftar di klinik ini.',
        );
      }
      if (normalizePhone(existing.profile.phone) == cleanPhone) {
        throw const DuplicateAccountException(
          field: DuplicateField.phone,
          message: 'Nomor WhatsApp sudah terdaftar di klinik ini.',
        );
      }
    }

    // Hapus pendaftaran pending sebelumnya bila pengguna mengulang daftar.
    _accounts.removeWhere(
      (a) =>
          a.facilityId == facilityId &&
          !a.isVerified &&
          (normalizeDigits(a.profile.nik) == cleanNik ||
              normalizePhone(a.profile.phone) == cleanPhone),
    );

    final profile = PatientProfile(
      id: 'pat_${_clock().millisecondsSinceEpoch}',
      name: name.trim(),
      nik: cleanNik,
      dob: dob,
      gender: gender,
      phone: cleanPhone,
    );

    _accounts.add(
      _MockAccountRecord(
        facilityId: facilityId,
        profile: profile,
        pin: pin.trim(),
        consent: ConsentRecord(
          terms: agreedTerms,
          privacy: agreedPrivacy,
          version: consentVersion,
          acceptedAt: _clock(),
        ),
        isVerified: false,
      ),
    );

    return profile;
  }

  @override
  Future<String> requestOtp({
    required String facilityId,
    required String phone,
    required OtpPurpose purpose,
  }) async {
    await _delay();

    String targetPhone;
    if (purpose == OtpPurpose.recovery) {
      final account = _findAccount(facilityId, phone);
      if (account == null) {
        throw const AccountNotFoundException();
      }
      targetPhone = normalizePhone(account.profile.phone);
    } else {
      targetPhone = normalizePhone(phone);
    }

    final key = _otpKey(facilityId, targetPhone, purpose);
    _otpChallenges[key] = _OtpChallenge(
      facilityId: facilityId,
      phone: targetPhone,
      purpose: purpose,
    );
    return targetPhone;
  }

  @override
  Future<AuthSession?> verifyOtp({
    required String facilityId,
    required String phone,
    required String code,
    required OtpPurpose purpose,
  }) async {
    await _delay();

    final normalizedPhone = normalizePhone(phone);
    final key = _otpKey(facilityId, normalizedPhone, purpose);
    final challenge = _otpChallenges[key] ??
        _OtpChallenge(
          facilityId: facilityId,
          phone: normalizedPhone,
          purpose: purpose,
        );
    _otpChallenges[key] = challenge;

    if (challenge.attempts >= _maxOtpAttempts) {
      throw const InvalidOtpException(
        remainingAttempts: 0,
        isMaxAttemptsReached: true,
        message: 'Batas 5 kali percobaan OTP tercapai. Kirim ulang kode baru.',
      );
    }

    if (code.trim() != _validOtpCode) {
      challenge.attempts += 1;
      final remaining = _maxOtpAttempts - challenge.attempts;
      if (remaining <= 0) {
        throw const InvalidOtpException(
          remainingAttempts: 0,
          isMaxAttemptsReached: true,
          message: 'Batas 5 kali percobaan OTP tercapai. Kirim ulang kode baru.',
        );
      }
      throw InvalidOtpException(
        remainingAttempts: remaining,
        isMaxAttemptsReached: false,
        message: 'Kode OTP salah. Sisa $remaining percobaan.',
      );
    }

    challenge.verified = true;

    if (purpose == OtpPurpose.register) {
      _MockAccountRecord? pending;
      for (final account in _accounts) {
        if (account.facilityId == facilityId &&
            normalizePhone(account.profile.phone) == normalizedPhone) {
          pending = account;
          break;
        }
      }
      if (pending == null) {
        throw const InvalidOtpException(
          remainingAttempts: 0,
          isMaxAttemptsReached: true,
          message: 'Data pendaftaran tidak ditemukan. Silakan daftar ulang.',
        );
      }

      pending.isVerified = true;
      _otpChallenges.remove(key);

      final session = AuthSession(
        token: 'tok_${pending.profile.id}_${_clock().millisecondsSinceEpoch}',
        facilityId: facilityId,
        patient: pending.profile,
      );
      await _persistSession(session);
      return session;
    }

    return null;
  }

  @override
  Future<void> resetPin({
    required String facilityId,
    required String phone,
    required String newPin,
  }) async {
    await _delay();

    final normalizedPhone = normalizePhone(phone);
    final key = _otpKey(facilityId, normalizedPhone, OtpPurpose.recovery);
    final challenge = _otpChallenges[key];
    if (challenge == null || !challenge.verified) {
      throw const InvalidOtpException(
        remainingAttempts: 0,
        isMaxAttemptsReached: true,
        message: 'Sesi verifikasi OTP tidak valid. Ulangi proses Lupa PIN.',
      );
    }

    final account = _findAccount(facilityId, normalizedPhone);
    if (account == null) {
      throw const AccountNotFoundException();
    }

    account.pin = newPin.trim();
    account.failedPinAttempts = 0;
    account.lockedUntil = null;
    _otpChallenges.remove(key);
  }

  @override
  Future<void> changePin({
    required String facilityId,
    required String patientId,
    required String currentPin,
    required String newPin,
  }) async {
    await _delay();

    final now = _clock();
    final account = _findActiveAccountById(facilityId, patientId);
    if (account == null) {
      throw const InvalidCredentialsException();
    }

    _checkLockout(account, now);

    if (account.pin != currentPin.trim()) {
      _recordFailedPinAttempt(
        account,
        now,
        nonLockException: const WrongPinException(),
      );
    }

    final cleanNewPin = newPin.trim();
    final weakError = PinValidator.validateNewPin(cleanNewPin);
    if (weakError != null) {
      throw WeakPinException(weakError);
    }

    if (cleanNewPin == account.pin) {
      throw const SamePinException();
    }

    account.pin = cleanNewPin;
    account.failedPinAttempts = 0;
    account.lockedUntil = null;
  }

  // Rilis Play Store juga mewajibkan jalur permintaan hapus akun lewat web;
  // disiapkan di tahap backend.
  @override
  Future<void> deleteAccount({
    required String facilityId,
    required String patientId,
    required String pin,
  }) async {
    await _delay();

    final now = _clock();
    final account = _findActiveAccountById(facilityId, patientId);
    if (account == null) {
      throw const InvalidCredentialsException();
    }

    _checkLockout(account, now);

    if (account.pin != pin.trim()) {
      _recordFailedPinAttempt(
        account,
        now,
        nonLockException: const WrongPinException(
          'PIN yang dimasukkan salah. Periksa kembali PIN Anda.',
        ),
      );
    }

    // ERD H.5: akun ditandai deleted_at, data pribadi dianonimkan,
    // NIK & nomor dilepas agar bisa mendaftar lagi sebagai akun baru.
    account.deletedAt = now;
    account.failedPinAttempts = 0;
    account.lockedUntil = null;
    account.profile = account.profile.copyWith(
      name: 'Pengguna Terhapus',
      nik: '',
      phone: '',
    );
    await logout();
  }

  @override
  Future<AuthSession?> getSavedSession() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_sessionKey);
    if (raw == null || raw.isEmpty) return null;

    try {
      final decoded = jsonDecode(raw) as Map<String, dynamic>;
      final session = AuthSession.fromJson(decoded);
      if (session.token.isEmpty) return null;
      return session;
    } catch (_) {
      await prefs.remove(_sessionKey);
      return null;
    }
  }

  @override
  Future<void> logout() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_sessionKey);
  }

  /// Hanya menyimpan token sesi & profil pasien — PIN tidak pernah disimpan.
  Future<void> _persistSession(AuthSession session) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_sessionKey, jsonEncode(session.toJson()));
  }

  /// Helper pengujian untuk memeriksa status anonimisasi akun terhapus.
  bool isAccountDeleted(String patientId) {
    for (final account in _accounts) {
      if (account.profile.id == patientId) {
        return account.isDeleted;
      }
    }
    return false;
  }

  /// Helper pengujian untuk memeriksa nama tersimpan berdasarkan ID pasien.
  String? getStoredNameById(String patientId) {
    for (final account in _accounts) {
      if (account.profile.id == patientId) {
        return account.profile.name;
      }
    }
    return null;
  }

  /// Helper untuk pengujian unit memverifikasi catatan persetujuan tersimpan.
  ConsentRecord? getRecordedConsent(String facilityId, String nik) {
    final cleanNik = normalizeDigits(nik);
    for (final account in _accounts) {
      if (account.facilityId == facilityId &&
          !account.isDeleted &&
          normalizeDigits(account.profile.nik) == cleanNik) {
        return account.consent;
      }
    }
    return null;
  }
}
