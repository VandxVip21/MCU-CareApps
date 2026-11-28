import '../../../core/router/app_routes.dart';
import '../../../core/utils/app_clock.dart';
import '../models/app_notification.dart';
import 'notification_repository.dart';

/// Implementasi mock [NotificationRepository].
class MockNotificationRepository implements NotificationRepository {
  MockNotificationRepository({
    this.simulatedDelay = const Duration(milliseconds: 180),
    AppClock? clock,
  }) : _clock = clock ?? systemClock {
    _seed();
  }

  final Duration simulatedDelay;
  final AppClock _clock;
  final List<AppNotification> _items = [];
  int _counter = 100;
  bool _simulateError = false;

  void setSimulateError(bool enabled) {
    _simulateError = enabled;
  }

  void _seed() {
    // DATA CONTOH — 7 notifikasi bervariasi lintas hari ini, kemarin, dan minggu lalu.
    final now = _clock();
    final yesterday = DateTime(now.year, now.month, now.day)
        .subtract(const Duration(days: 1));
    final fourDaysAgo = DateTime(now.year, now.month, now.day)
        .subtract(const Duration(days: 4));
    final sixDaysAgo = DateTime(now.year, now.month, now.day)
        .subtract(const Duration(days: 6));
    final nineDaysAgo = DateTime(now.year, now.month, now.day)
        .subtract(const Duration(days: 9));

    _items
      ..clear()
      ..addAll([
        AppNotification(
          id: 'notif-1',
          title: 'Hasil MCU Executive Gold Siap',
          body:
              'Hasil pemeriksaan Anda telah divalidasi dokter. Ketuk untuk melihat detail hasil.',
          createdAt: now.subtract(const Duration(minutes: 25)),
          isRead: false,
          route: AppRoutes.resultDetailLocation('bkg-hist-2026-01'),
          type: NotificationType.resultPublished,
        ),
        AppNotification(
          id: 'notif-2',
          title: 'Selamat Datang di MCU-Care',
          body:
              'Pilih paket Medical Check-Up sesuai kebutuhan Anda dan tentukan jadwal kedatangan.',
          createdAt: now.subtract(const Duration(hours: 2)),
          isRead: false,
          type: NotificationType.general,
        ),
        AppNotification(
          id: 'notif-3',
          title: 'Giliran Pos Pengambilan Darah',
          body:
              'Silakan menuju Ruang Laboratorium 1 untuk pemeriksaan selanjutnya.',
          createdAt: DateTime(yesterday.year, yesterday.month, yesterday.day, 15, 10),
          isRead: false,
          type: NotificationType.stationTurn,
        ),
        AppNotification(
          id: 'notif-4',
          title: 'Revisi Hasil MCU Executive Gold',
          body:
              'Dokter telah memperbarui catatan hasil MCU Anda. Ketuk untuk meninjau perubahan.',
          createdAt: DateTime(yesterday.year, yesterday.month, yesterday.day, 10, 45),
          isRead: true,
          route: AppRoutes.resultDetailLocation('bkg-hist-2026-01'),
          type: NotificationType.resultRevision,
        ),
        AppNotification(
          id: 'notif-5',
          title: 'Pengingat Jadwal & Persiapan Puasa',
          body:
              'Untuk pemeriksaan profil lipid & gula darah puasa, disarankan berpuasa 10–12 jam sebelum jadwal.',
          createdAt: DateTime(fourDaysAgo.year, fourDaysAgo.month, fourDaysAgo.day, 16, 30),
          isRead: true,
          type: NotificationType.scheduleReminder,
        ),
        AppNotification(
          id: 'notif-6',
          title: 'Hasil MCU Basic Sehat Terbit',
          body:
              'Riwayat hasil MCU Basic Sehat Anda dapat dibuka kembali kapan saja.',
          createdAt: DateTime(sixDaysAgo.year, sixDaysAgo.month, sixDaysAgo.day, 9, 15),
          isRead: true,
          route: AppRoutes.resultDetailLocation('bkg-hist-2025-01'),
          type: NotificationType.resultPublished,
        ),
        AppNotification(
          id: 'notif-7',
          title: 'Informasi Pembayaran di Klinik',
          body:
              'Seluruh pembayaran paket MCU dilakukan langsung di kasir klinik saat hari kedatangan.',
          createdAt: DateTime(nineDaysAgo.year, nineDaysAgo.month, nineDaysAgo.day, 11, 0),
          isRead: true,
          type: NotificationType.general,
        ),
      ]);
  }

  @override
  Future<List<AppNotification>> getNotifications({
    required String facilityId,
    required String patientId,
  }) async {
    if (simulatedDelay > Duration.zero) {
      await Future<void>.delayed(simulatedDelay);
    }
    if (_simulateError) {
      throw Exception('Gagal memuat daftar notifikasi. Coba lagi.');
    }
    final sorted = [..._items]
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return List<AppNotification>.unmodifiable(sorted);
  }

  @override
  Future<void> markAsRead(String notificationId) async {
    final idx = _items.indexWhere((n) => n.id == notificationId);
    if (idx != -1) {
      _items[idx] = _items[idx].copyWith(isRead: true);
    }
  }

  @override
  Future<void> markAllRead() async {
    for (var i = 0; i < _items.length; i++) {
      _items[i] = _items[i].copyWith(isRead: true);
    }
  }

  @override
  Future<void> addNotification({
    required String title,
    required String body,
    String? route,
    NotificationType type = NotificationType.general,
  }) async {
    _counter += 1;
    _items.insert(
      0,
      AppNotification(
        id: 'notif-$_counter',
        title: title,
        body: body,
        createdAt: _clock(),
        isRead: false,
        route: route,
        type: type,
      ),
    );
  }

  @override
  Future<void> resetMockData() async {
    _counter = 100;
    _simulateError = false;
    _seed();
  }
}
