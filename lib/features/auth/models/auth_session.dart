import 'patient_profile.dart';

/// Tujuan permintaan OTP WhatsApp.
enum OtpPurpose {
  register,
  recovery,
}

/// Catatan persetujuan Syarat & Ketentuan serta Kebijakan Privasi saat daftar.
class ConsentRecord {
  const ConsentRecord({
    required this.terms,
    required this.privacy,
    required this.version,
    required this.acceptedAt,
  });

  final bool terms;
  final bool privacy;
  final String version;
  final DateTime acceptedAt;

  Map<String, dynamic> toJson() {
    return {
      'terms': terms,
      'privacy': privacy,
      'version': version,
      'acceptedAt': acceptedAt.toIso8601String(),
    };
  }

  factory ConsentRecord.fromJson(Map<String, dynamic> json) {
    return ConsentRecord(
      terms: json['terms'] as bool? ?? false,
      privacy: json['privacy'] as bool? ?? false,
      version: json['version'] as String? ?? '1.0',
      acceptedAt: DateTime.tryParse(json['acceptedAt'] as String? ?? '') ??
          DateTime.now(),
    );
  }
}

/// Sesi autentikasi tersimpan di perangkat.
///
/// Hanya menyimpan [token], [facilityId], dan [patient]. PIN tidak pernah
/// disimpan pada perangkat.
class AuthSession {
  const AuthSession({
    required this.token,
    required this.facilityId,
    required this.patient,
  });

  final String token;
  final String facilityId;
  final PatientProfile patient;

  Map<String, dynamic> toJson() {
    return {
      'token': token,
      'facilityId': facilityId,
      'patient': patient.toJson(),
    };
  }

  factory AuthSession.fromJson(Map<String, dynamic> json) {
    return AuthSession(
      token: (json['token'] as String? ?? '').trim(),
      facilityId: (json['facilityId'] as String? ?? '').trim(),
      patient: PatientProfile.fromJson(
        json['patient'] as Map<String, dynamic>? ?? const {},
      ),
    );
  }
}
