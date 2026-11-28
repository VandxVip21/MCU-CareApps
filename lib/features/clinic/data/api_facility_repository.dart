import 'package:dio/dio.dart';

import '../../../core/network/api_client.dart';
import '../models/facility.dart';
import '../providers/facility_provider.dart';
import 'facility_repository.dart';

/// Implementasi REST API untuk [FacilityRepository] menuju backend MCU-Care.
class ApiFacilityRepository implements FacilityRepository {
  ApiFacilityRepository({required this.apiClient});

  final ApiClient apiClient;

  @override
  Future<Facility?> findByJoinCode(String joinCode) async {
    final normalized = joinCode.trim();
    if (normalized.isEmpty) return null;

    try {
      final response = await apiClient.get<Map<String, dynamic>>(
        '/facilities/by-code/${Uri.encodeComponent(normalized)}',
      );
      final body = response.data;
      final raw = body?['data'];
      if (raw is! Map<String, dynamic>) {
        return null;
      }
      return Facility.fromJson(raw);
    } on DioException catch (e) {
      final err = ApiErrorData.fromDioException(e);
      if (err.statusCode == 404 || err.code == 'FACILITY_NOT_FOUND') {
        return null;
      }
      if (err.statusCode == 403 ||
          err.code == 'FACILITY_INACTIVE' ||
          err.code == 'klinik_nonaktif') {
        throw FacilitySelectionException(err.message);
      }
      throw FacilitySelectionException(err.message);
    }
  }
}
