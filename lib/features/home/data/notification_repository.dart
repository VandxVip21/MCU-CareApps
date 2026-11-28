import '../models/app_notification.dart';

/// Kontrak repository notifikasi pasien.
abstract class NotificationRepository {
  /// Mengembalikan daftar notifikasi terurut terbaru terlebih dahulu.
  Future<List<AppNotification>> getNotifications({
    required String facilityId,
    required String patientId,
  });

  Future<void> markAsRead(String notificationId);

  Future<void> markAllRead();

  Future<void> addNotification({
    required String title,
    required String body,
    String? route,
    NotificationType type = NotificationType.general,
  });

  Future<void> resetMockData();
}
