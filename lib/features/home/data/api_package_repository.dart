import 'package:dio/dio.dart';

import '../../../core/network/api_client.dart';
import '../models/mcu_package.dart';
import 'package_repository.dart';

/// Implementasi REST API untuk [PackageRepository] menuju backend MCU-Care (`/api/v1/packages`).
class ApiPackageRepository implements PackageRepository {
  ApiPackageRepository({required this.apiClient});

  final ApiClient apiClient;
  bool _simulateError = false;

  @override
  bool get isSimulatingError => _simulateError;

  @override
  void setSimulateError(bool enabled) {
    _simulateError = enabled;
  }

  @override
  Future<List<McuPackage>> getPackages({required String facilityId}) async {
    if (_simulateError) {
      throw Exception('Simulasi gagal memuat daftar paket MCU.');
    }

    try {
      final response = await apiClient.get<Map<String, dynamic>>('/packages');
      final rawList = response.data?['data'];
      if (rawList is! List) return const [];

      return rawList
          .whereType<Map<String, dynamic>>()
          .map(_parsePackage)
          .toList();
    } on DioException catch (e) {
      throw Exception(ApiErrorData.fromDioException(e).message);
    }
  }

  @override
  Future<McuPackage?> getPackageById({
    required String facilityId,
    required String packageId,
  }) async {
    if (_simulateError) {
      throw Exception('Simulasi gagal memuat detail paket MCU.');
    }

    try {
      final response = await apiClient.get<Map<String, dynamic>>(
        '/packages/${Uri.encodeComponent(packageId)}',
      );
      final raw = response.data?['data'];
      if (raw is! Map<String, dynamic>) return null;
      return _parsePackage(raw);
    } on DioException catch (e) {
      final err = ApiErrorData.fromDioException(e);
      if (err.statusCode == 404) return null;
      throw Exception(err.message);
    }
  }

  @override
  Future<List<PreparationItem>> getPreparation(String packageId) async {
    try {
      final response = await apiClient.get<Map<String, dynamic>>(
        '/packages/${Uri.encodeComponent(packageId)}/preparations',
      );
      final rawList = response.data?['data'];
      if (rawList is! List) return const [];

      final items = <PreparationItem>[];
      for (var i = 0; i < rawList.length; i++) {
        final item = rawList[i];
        if (item is Map<String, dynamic>) {
          final order = (item['sort_order'] as num?)?.toInt() ?? (i + 1);
          final text = (item['text'] as String? ?? '').trim();
          if (text.isNotEmpty) {
            items.add(
              PreparationItem(
                id: 'prep-$packageId-$order',
                text: text,
                sortOrder: order,
              ),
            );
          }
        }
      }
      items.sort((a, b) => a.sortOrder.compareTo(b.sortOrder));
      return items;
    } on DioException catch (e) {
      throw Exception(ApiErrorData.fromDioException(e).message);
    }
  }

  McuPackage _parsePackage(Map<String, dynamic> json) {
    final rawStations = json['stations'];
    final stations = <PackageStationGroup>[];
    if (rawStations is List) {
      for (final s in rawStations) {
        if (s is Map<String, dynamic>) {
          final rawItems = s['items'];
          final itemNames = rawItems is List
              ? rawItems.map((e) => e.toString()).toList()
              : <String>[];
          stations.add(
            PackageStationGroup(
              order: (s['sequence_no'] as num?)?.toInt() ?? (stations.length + 1),
              stationName: (s['station_name'] as String? ?? '').trim(),
              items: itemNames,
            ),
          );
        }
      }
      stations.sort((a, b) => a.order.compareTo(b.order));
    }

    final fastingHours = (json['fasting_hours'] as num?)?.toInt() ?? 0;
    final rawOriginalPrice = json['original_price'];

    return McuPackage(
      id: (json['id'] as String? ?? '').trim(),
      facilityId: (json['facility_id'] as String? ?? '').trim(),
      name: (json['name'] as String? ?? '').trim(),
      category: PackageCategory.fromSlug(json['category'] as String?) ??
          PackageCategory.basic,
      subtitle: (json['subtitle'] as String? ?? '').trim(),
      description: (json['description'] as String? ?? '').trim(),
      price: (json['price'] as num?)?.round() ?? 0,
      originalPrice:
          rawOriginalPrice is num ? rawOriginalPrice.round() : null,
      durationLabel: (json['duration_label'] as String? ?? '').trim().isNotEmpty
          ? (json['duration_label'] as String).trim()
          : '± 2 jam',
      fastingLabel: (json['fasting_label'] as String? ?? '').trim().isNotEmpty
          ? (json['fasting_label'] as String).trim()
          : (fastingHours > 0 ? '$fastingHours Jam' : 'Tanpa Puasa'),
      fastingHours: fastingHours,
      isPopular: json['is_popular'] as bool? ?? false,
      stations: stations,
    );
  }
}
