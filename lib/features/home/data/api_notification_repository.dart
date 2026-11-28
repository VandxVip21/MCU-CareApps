import 'package:dio/dio.dart';

import '../../../core/network/api_client.dart';
import '../models/app_notification.dart';
import 'notification_repository.dart';

/// Implementasi REST API untuk [NotificationRepository] menuju backend MCU-Care (`/api/v1/notifications`).
class ApiNotificationRepository implements NotificationRepository {
  ApiNotificationRepository({required this.apiClient});

  final ApiClient apiClient;
  final List<AppNotification> _localExtras = [];
  List<AppNotification> _lastFetched = const [];

  @override
  Future<List<AppNotification>> getNotifications({
    required String facilityId,
    required String patientId,
  }) async {
    try {
      final response = await apiClient.get<Map<String, dynamic>>(
        '/notifications',
        queryParameters: const {'per_page': 50},
      );
      final rawList = response.data?['data'];
      final remote = rawList is List
          ? rawList
              .whereType<Map<String, dynamic>>()
              .map(_parseNotification)
              .toList()
          : <AppNotification>[];

      _lastFetched = remote;
      final merged = [..._localExtras, ...remote]
        ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
      return merged;
    } on DioException catch (e) {
      throw Exception(ApiErrorData.fromDioException(e).message);
    }
  }

  @override
  Future<void> markAsRead(String notificationId) async {
    final localIdx = _localExtras.indexWhere((n) => n.id == notificationId);
    if (localIdx != -1) {
      _localExtras[localIdx] = _localExtras[localIdx].copyWith(isRead: true);
      return;
    }

    try {
      await apiClient.post<Map<String, dynamic>>(
        '/notifications/${Uri.encodeComponent(notificationId)}/read',
      );
    } on DioException catch (e) {
      throw Exception(ApiErrorData.fromDioException(e).message);
    }
  }

  @override
  Future<void> markAllRead() async {
    for (var i = 0; i < _localExtras.length; i++) {
      _localExtras[i] = _localExtras[i].copyWith(isRead: true);
    }
    for (final item in _lastFetched.where((n) => !n.isRead)) {
      try {
        await apiClient.post<Map<String, dynamic>>(
          '/notifications/${Uri.encodeComponent(item.id)}/read',
        );
      } catch (_) {
        // Lanjutkan menandai notifikasi lainnya.
      }
    }
  }

  @override
  Future<void> addNotification({
    required String title,
    required String body,
    String? route,
    NotificationType type = NotificationType.general,
  }) async {
    _localExtras.insert(
      0,
      AppNotification(
        id: 'local-${DateTime.now().microsecondsSinceEpoch}',
        title: title,
        body: body,
        createdAt: DateTime.now(),
        route: route,
        type: type,
      ),
    );
  }

  @override
  Future<void> resetMockData() async {
    _localExtras.clear();
  }

  AppNotification _parseNotification(Map<String, dynamic> json) {
    final rawType = (json['type'] as String? ?? '').trim().toLowerCase();
    final type = switch (rawType) {
      'result_published' => NotificationType.resultPublished,
      'revision' || 'result_revision' => NotificationType.resultRevision,
      'station_turn' => NotificationType.stationTurn,
      'reminder' || 'schedule_reminder' => NotificationType.scheduleReminder,
      _ => NotificationType.general,
    };

    return AppNotification(
      id: (json['id'] as String? ?? '').trim(),
      title: (json['title'] as String? ?? '').trim(),
      body: (json['body'] as String? ?? '').trim(),
      createdAt:
          DateTime.tryParse(json['created_at'] as String? ?? '') ??
              DateTime.now(),
      isRead: json['is_read'] as bool? ?? (json['read_at'] != null),
      type: type,
    );
  }
}
