import 'package:dio/dio.dart';

import '../../../core/network/api_client.dart';
import '../models/result_models.dart';
import 'result_repository.dart';

/// Implementasi REST API untuk [ResultRepository] menuju backend MCU-Care (`/api/v1/results`).
///
/// Sesuai aturan keamanan: hasil medis hanya dimuat dari server untuk booking
/// berstatus `published` dan TIDAK pernah ditulis ke disk/SharedPreferences.
class ApiResultRepository implements ResultRepository {
  ApiResultRepository({required this.apiClient});

  final ApiClient apiClient;
  bool _simulateError = false;

  @override
  bool get isSimulatingError => _simulateError;

  @override
  void setSimulateError(bool enabled) {
    _simulateError = enabled;
  }

  @override
  Future<List<ResultSummary>> listPublishedSummaries({
    required String facilityId,
    required String patientId,
  }) async {
    if (_simulateError) {
      throw Exception('Simulasi gagal memuat riwayat hasil MCU.');
    }

    try {
      final response = await apiClient.get<Map<String, dynamic>>(
        '/results',
        queryParameters: const {'per_page': 50},
      );
      final rawList = response.data?['data'];
      if (rawList is! List) return const [];

      return rawList.whereType<Map<String, dynamic>>().map((json) {
        final pkg = json['package'] as Map<String, dynamic>?;
        final slot = json['slot'] as Map<String, dynamic>?;
        final summary = json['conclusion_summary'] as Map<String, dynamic>?;
        final examDate = DateTime.tryParse(
              (slot?['slot_date'] as String? ??
                      json['created_at'] as String? ??
                      '')
                  .trim(),
            ) ??
            DateTime.now();

        return ResultSummary(
          bookingId: (json['id'] as String? ?? '').trim(),
          bookingCode: (json['booking_code'] as String? ?? '').trim(),
          packageName: (pkg?['name'] as String? ?? 'Paket MCU').trim(),
          examDate: DateTime(examDate.year, examDate.month, examDate.day),
          fitnessStatus:
              _parseFitnessStatus(summary?['fitness_status'] as String?),
          abnormalCount: (summary?['abnormal_count'] as num?)?.toInt() ?? 0,
          isRevised: summary?['is_revised'] as bool? ?? false,
        );
      }).toList();
    } on DioException catch (e) {
      throw Exception(ApiErrorData.fromDioException(e).message);
    }
  }

  @override
  Future<ResultBundle?> getPublishedResult({
    required String bookingId,
    required String patientId,
  }) async {
    if (_simulateError) {
      throw Exception('Simulasi gagal memuat detail hasil MCU.');
    }

    try {
      final response = await apiClient.get<Map<String, dynamic>>(
        '/bookings/${Uri.encodeComponent(bookingId)}/result',
      );
      final data = response.data?['data'];
      if (data is! Map<String, dynamic>) return null;

      final pkg = data['package'] as Map<String, dynamic>?;
      final conclusionJson =
          data['medical_conclusion'] as Map<String, dynamic>?;
      if (conclusionJson == null) return null;

      final rawResults = data['results'];
      final results = rawResults is List
          ? rawResults
              .whereType<Map<String, dynamic>>()
              .map(_parseResultItem)
              .toList()
          : <McuResult>[];

      final examDate =
          DateTime.tryParse((data['checkup_date'] as String? ?? '').trim()) ??
              DateTime.tryParse(
                (conclusionJson['published_at'] as String? ?? '').trim(),
              ) ??
              DateTime.now();

      return ResultBundle(
        bookingId: (data['booking_id'] as String? ?? bookingId).trim(),
        bookingCode: (data['booking_code'] as String? ?? '').trim(),
        packageName: (pkg?['name'] as String? ?? 'Paket MCU').trim(),
        examDate: DateTime(examDate.year, examDate.month, examDate.day),
        isRevised: data['is_revised'] as bool? ?? false,
        revisedAt: data['revised_at'] != null
            ? DateTime.tryParse(data['revised_at'] as String)
            : null,
        conclusion: MedicalConclusion(
          fitnessStatus: _parseFitnessStatus(
            conclusionJson['fitness_status'] as String?,
          ),
          summary: (conclusionJson['summary'] as String? ?? '').trim(),
          recommendation:
              (conclusionJson['recommendation'] as String? ?? '').trim(),
          doctorName: (conclusionJson['doctor_name'] as String? ?? '').trim(),
          publishedAt: DateTime.tryParse(
                (conclusionJson['published_at'] as String? ?? '').trim(),
              ) ??
              DateTime.now(),
          doctorSip: (conclusionJson['doctor_sip'] as String? ?? '').trim(),
          pdfVerifyToken:
              (conclusionJson['pdf_verify_token'] as String? ?? '').trim(),
        ),
        results: results,
      );
    } on DioException catch (e) {
      final err = ApiErrorData.fromDioException(e);
      if (err.statusCode == 403 ||
          err.statusCode == 404 ||
          err.code == 'RESULT_NOT_PUBLISHED') {
        return null;
      }
      throw Exception(err.message);
    }
  }

  McuResult _parseResultItem(Map<String, dynamic> json) {
    final rawNum = json['value_numeric'];
    return McuResult(
      id: (json['id'] as String? ?? '').trim(),
      parameterName: (json['parameter_name'] as String? ?? '').trim(),
      category: _parseCategory(json['category'] as String?),
      unit: json['unit'] as String?,
      valueNumeric: rawNum is num ? rawNum.toDouble() : null,
      valueText: json['value_text'] as String?,
      flag: _parseFlag(json['flag'] as String?),
      referenceText: json['reference_text'] as String?,
    );
  }

  ResultCategory _parseCategory(String? value) {
    final normalized = (value ?? '').trim().toLowerCase();
    if (normalized.contains('radio')) return ResultCategory.radiologi;
    if (normalized.contains('ekg') || normalized.contains('jantung')) {
      return ResultCategory.ekg;
    }
    if (normalized.contains('fisik')) return ResultCategory.pemeriksaanFisik;
    return ResultCategory.laboratorium;
  }

  ResultFlag _parseFlag(String? value) {
    return switch ((value ?? '').trim().toLowerCase()) {
      'low' => ResultFlag.low,
      'high' => ResultFlag.high,
      'critical' => ResultFlag.critical,
      _ => ResultFlag.normal,
    };
  }

  FitnessStatus _parseFitnessStatus(String? value) {
    return switch ((value ?? '').trim().toLowerCase()) {
      'fit_with_note' || 'fitwithnote' => FitnessStatus.fitWithNote,
      'unfit' => FitnessStatus.unfit,
      _ => FitnessStatus.fit,
    };
  }
}
