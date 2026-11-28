import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/network/api_client.dart';
import '../models/auth_exceptions.dart';
import '../models/auth_session.dart';
import '../models/patient_profile.dart';
import 'auth_repository.dart';

/// Implementasi REST API untuk [AuthRepository] menuju backend MCU-Care (`/api/v1/auth/*`).
class ApiAuthRepository implements AuthRepository {
  ApiAuthRepository({required this.apiClient});

  static const String _sessionStorageKey = 'mcu_care_api_auth_session_v1';

  final ApiClient apiClient;

  /// Menyimpan `recovery_token` singkat di memori setelah verifikasi OTP recovery.
  final Map<String, String> _recoveryTokens = {};

  /// Menghindari pengiriman OTP ganda tepat setelah `/auth/register` (yang sudah mengirim OTP).
  String? _recentRegisterOtpKey;
  DateTime? _recentRegisterOtpAt;

  @override
  Future<AuthSession> login({
    required String facilityId,
    required String identifier,
    required String pin,
  }) async {
    try {
      final response = await apiClient.post<Map<String, dynamic>>(
        '/auth/login',
        data: {
          'facility_id': facilityId,
          'identifier': identifier.trim(),
          'pin': pin.trim(),
        },
      );

      final data = _extractDataMap(response.data);
      final token = (data['token'] as String? ?? '').trim();
      final patientJson = data['patient'] as Map<String, dynamic>? ?? const {};
      final resolvedFacilityId =
          (patientJson['facility_id'] as String? ?? facilityId).trim();

      final session = AuthSession(
        token: token,
        facilityId: resolvedFacilityId,
        patient: PatientProfile.fromJson(patientJson),
      );

      await _saveSession(session);
      return session;
    } on DioException catch (e) {
      _rethrowAuthException(e);
    }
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
    String consentVersion = '1.0',
  }) async {
    try {
      final dobStr =
          '${dob.year.toString().padLeft(4, '0')}-${dob.month.toString().padLeft(2, '0')}-${dob.day.toString().padLeft(2, '0')}';

      final response = await apiClient.post<Map<String, dynamic>>(
        '/auth/register',
        data: {
          'facility_id': facilityId,
          'name': name.trim(),
          'nik': nik.replaceAll(RegExp(r'\D'), ''),
          'dob': dobStr,
          'gender': gender.name,
          'phone': phone.trim(),
          'pin': pin.trim(),
          'agreed_terms': agreedTerms,
          'agreed_privacy': agreedPrivacy,
          'consent_version': consentVersion,
        },
      );

      final data = _extractDataMap(response.data);
      final patientJson = data['patient'] as Map<String, dynamic>? ?? const {};
      final profile = PatientProfile.fromJson(patientJson);

      _recentRegisterOtpKey = '$facilityId|${profile.phone}';
      _recentRegisterOtpAt = DateTime.now();

      return profile;
    } on DioException catch (e) {
      _rethrowAuthException(e);
    }
  }

  @override
  Future<String> requestOtp({
    required String facilityId,
    required String phone,
    required OtpPurpose purpose,
  }) async {
    final normalizedPhone = phone.trim();
    final registerKey = '$facilityId|$normalizedPhone';

    // Endpoint /auth/register di backend sudah otomatis mengirim OTP pertama.
    if (purpose == OtpPurpose.register &&
        _recentRegisterOtpKey == registerKey &&
        _recentRegisterOtpAt != null &&
        DateTime.now().difference(_recentRegisterOtpAt!).inSeconds < 10) {
      _recentRegisterOtpKey = null;
      _recentRegisterOtpAt = null;
      return normalizedPhone;
    }

    try {
      await apiClient.post<Map<String, dynamic>>(
        '/auth/otp/request',
        data: {
          'facility_id': facilityId,
          'phone': normalizedPhone,
          'purpose': purpose.name,
        },
      );
      return normalizedPhone;
    } on DioException catch (e) {
      _rethrowAuthException(e);
    }
  }

  @override
  Future<AuthSession?> verifyOtp({
    required String facilityId,
    required String phone,
    required String code,
    required OtpPurpose purpose,
  }) async {
    final normalizedPhone = phone.trim();
    try {
      final response = await apiClient.post<Map<String, dynamic>>(
        '/auth/otp/verify',
        data: {
          'facility_id': facilityId,
          'phone': normalizedPhone,
          'code': code.trim(),
          'purpose': purpose.name,
        },
      );

      final data = _extractDataMap(response.data);

      if (purpose == OtpPurpose.register) {
        final token = (data['token'] as String? ?? '').trim();
        final patientJson =
            data['patient'] as Map<String, dynamic>? ?? const {};
        final session = AuthSession(
          token: token,
          facilityId:
              (patientJson['facility_id'] as String? ?? facilityId).trim(),
          patient: PatientProfile.fromJson(patientJson),
        );
        await _saveSession(session);
        return session;
      }

      final recoveryToken = (data['recovery_token'] as String? ?? '').trim();
      if (recoveryToken.isNotEmpty) {
        _recoveryTokens['$facilityId|$normalizedPhone'] = recoveryToken;
      }
      return null;
    } on DioException catch (e) {
      _rethrowAuthException(e);
    }
  }

  @override
  Future<void> resetPin({
    required String facilityId,
    required String phone,
    required String newPin,
  }) async {
    final key = '$facilityId|${phone.trim()}';
    final recoveryToken = _recoveryTokens[key] ?? '';

    try {
      await apiClient.post<Map<String, dynamic>>(
        '/auth/pin/reset',
        data: {
          'facility_id': facilityId,
          'phone': phone.trim(),
          'recovery_token': recoveryToken,
          'new_pin': newPin.trim(),
        },
      );
      _recoveryTokens.remove(key);
    } on DioException catch (e) {
      _rethrowAuthException(e);
    }
  }

  @override
  Future<void> changePin({
    required String facilityId,
    required String patientId,
    required String currentPin,
    required String newPin,
  }) async {
    final savedBefore = await _readLocalSession();

    try {
      await apiClient.post<Map<String, dynamic>>(
        '/auth/pin/change',
        data: {
          'current_pin': currentPin.trim(),
          'new_pin': newPin.trim(),
        },
      );
    } on DioException catch (e) {
      _rethrowAuthException(e);
    }

    // Backend mencabut seluruh token lama saat ubah PIN.
    // Segarkan token sesi untuk perangkat ini menggunakan PIN baru agar pengguna tetap masuk.
    final phone = savedBefore?.patient.phone ?? '';
    if (phone.isNotEmpty) {
      try {
        await login(
          facilityId: facilityId,
          identifier: phone,
          pin: newPin.trim(),
        );
      } catch (_) {
        await _clearLocalSession();
      }
    }
  }

  @override
  Future<void> deleteAccount({
    required String facilityId,
    required String patientId,
    required String pin,
  }) async {
    try {
      await apiClient.delete<Map<String, dynamic>>(
        '/auth/account',
        data: {'pin': pin.trim()},
      );
      await _clearLocalSession();
    } on DioException catch (e) {
      _rethrowAuthException(e);
    }
  }

  @override
  Future<AuthSession?> getSavedSession() async {
    final local = await _readLocalSession();
    if (local == null || local.token.isEmpty) {
      apiClient.setAuthToken(null);
      return null;
    }

    apiClient.setAuthToken(local.token);

    try {
      final response = await apiClient.get<Map<String, dynamic>>('/auth/me');
      final data = _extractDataMap(response.data);
      final patientJson = data['patient'] as Map<String, dynamic>?;
      if (patientJson == null) {
        return local;
      }

      final refreshed = AuthSession(
        token: local.token,
        facilityId:
            (patientJson['facility_id'] as String? ?? local.facilityId).trim(),
        patient: PatientProfile.fromJson(patientJson),
      );
      await _saveSession(refreshed);
      return refreshed;
    } on DioException catch (e) {
      final status = e.response?.statusCode;
      if (status == 401 || status == 403) {
        await _clearLocalSession();
        return null;
      }
      // Jika jaringan sedang lambat/sementara putus, pertahankan sesi lokal agar tidak langsung ter-logout.
      return local;
    }
  }

  @override
  Future<void> logout() async {
    if (apiClient.hasAuthToken) {
      try {
        await apiClient.post<Map<String, dynamic>>('/auth/logout');
      } catch (_) {
        // Tetap bersihkan sesi lokal walau permintaan logout gagal.
      }
    }
    await _clearLocalSession();
  }

  Future<void> _saveSession(AuthSession session) async {
    apiClient.setAuthToken(session.token);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_sessionStorageKey, jsonEncode(session.toJson()));
  }

  Future<AuthSession?> _readLocalSession() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_sessionStorageKey);
    if (raw == null || raw.isEmpty) return null;
    try {
      final decoded = jsonDecode(raw);
      if (decoded is Map<String, dynamic>) {
        final session = AuthSession.fromJson(decoded);
        if (session.token.isNotEmpty) return session;
      }
    } catch (_) {
      // Abaikan cache sesi rusak.
    }
    return null;
  }

  Future<void> _clearLocalSession() async {
    apiClient.setAuthToken(null);
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_sessionStorageKey);
  }

  Map<String, dynamic> _extractDataMap(Map<String, dynamic>? body) {
    final data = body?['data'];
    if (data is Map<String, dynamic>) {
      return data;
    }
    return const {};
  }

  Never _rethrowAuthException(DioException e) {
    final err = ApiErrorData.fromDioException(e);
    switch (err.code) {
      case 'ACCOUNT_LOCKED':
        final rawUntil = err.details['locked_until'] as String?;
        final retrySeconds = (err.details['retry_after_seconds'] as num?)?.toInt();
        final unlockAt = DateTime.tryParse(rawUntil ?? '') ??
            DateTime.now().add(Duration(seconds: retrySeconds ?? 900));
        throw AccountLockedException(unlockAt: unlockAt);
      case 'INVALID_CREDENTIALS':
        throw InvalidCredentialsException(err.message);
      case 'WRONG_PIN':
        throw WrongPinException(err.message);
      case 'SAME_PIN':
        throw SamePinException(err.message);
      case 'WEAK_PIN':
        throw WeakPinException(err.message);
      case 'DUPLICATE_ACCOUNT':
        final fieldStr = (err.details['field'] as String? ?? '').toLowerCase();
        throw DuplicateAccountException(
          field: fieldStr.contains('phone')
              ? DuplicateField.phone
              : DuplicateField.nik,
          message: err.message,
        );
      case 'INVALID_OTP':
      case 'OTP_EXPIRED':
        final remaining =
            (err.details['remaining_attempts'] as num?)?.toInt() ?? 1;
        throw InvalidOtpException(
          remainingAttempts: remaining,
          isMaxAttemptsReached: false,
          message: err.message,
        );
      case 'OTP_MAX_ATTEMPTS':
        throw InvalidOtpException(
          remainingAttempts: 0,
          isMaxAttemptsReached: true,
          message: err.message,
        );
      case 'ACTIVE_BOOKING_EXISTS':
        throw ActiveBookingBlockingDeletionException(err.message);
      case 'ACCOUNT_NOT_FOUND':
        throw AccountNotFoundException(err.message);
      default:
        throw Exception(err.message);
    }
  }
}
