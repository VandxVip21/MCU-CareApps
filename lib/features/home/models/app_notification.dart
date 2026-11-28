import 'package:intl/intl.dart';

/// Jenis notifikasi pasien agar setiap item memiliki ikon yang sesuai
/// (tidak hanya mengandalkan warna).
enum NotificationType {
  resultPublished,
  stationTurn,
  resultRevision,
  scheduleReminder,
  general,
}

/// Model notifikasi pasien MCU-Care.
class AppNotification {
  const AppNotification({
    required this.id,
    required this.title,
    required this.body,
    required this.createdAt,
    this.isRead = false,
    this.route,
    this.type = NotificationType.general,
  });

  final String id;
  final String title;
  final String body;
  final DateTime createdAt;
  final bool isRead;

  /// Payload rute tujuan opsional (mis. `/results/{bookingId}`).
  final String? route;

  final NotificationType type;

  AppNotification copyWith({bool? isRead}) {
    return AppNotification(
      id: id,
      title: title,
      body: body,
      createdAt: createdAt,
      isRead: isRead ?? this.isRead,
      route: route,
      type: type,
    );
  }
}

/// Kelompok notifikasi berdasarkan hari ("Hari ini", "Kemarin", "Sebelumnya").
class NotificationGroup {
  const NotificationGroup({
    required this.label,
    required this.items,
  });

  final String label;
  final List<AppNotification> items;
}

/// Mengelompokkan notifikasi (terurut terbaru dulu) menjadi
/// `"Hari ini"`, `"Kemarin"`, dan `"Sebelumnya"`.
List<NotificationGroup> groupNotificationsByDate(
  List<AppNotification> items,
  DateTime now,
) {
  final sorted = [...items]
    ..sort((a, b) => b.createdAt.compareTo(a.createdAt));

  final todayStart = DateTime(now.year, now.month, now.day);
  final yesterdayStart = todayStart.subtract(const Duration(days: 1));

  final today = <AppNotification>[];
  final yesterday = <AppNotification>[];
  final earlier = <AppNotification>[];

  for (final item in sorted) {
    final itemDay = DateTime(
      item.createdAt.year,
      item.createdAt.month,
      item.createdAt.day,
    );
    if (!itemDay.isBefore(todayStart)) {
      today.add(item);
    } else if (!itemDay.isBefore(yesterdayStart)) {
      yesterday.add(item);
    } else {
      earlier.add(item);
    }
  }

  return [
    if (today.isNotEmpty) NotificationGroup(label: 'Hari ini', items: today),
    if (yesterday.isNotEmpty)
      NotificationGroup(label: 'Kemarin', items: yesterday),
    if (earlier.isNotEmpty)
      NotificationGroup(label: 'Sebelumnya', items: earlier),
  ];
}

/// Memformat waktu relatif notifikasi dalam bahasa Indonesia menggunakan `intl` `id_ID`.
String formatRelativeNotificationTime(DateTime createdAt, DateTime now) {
  final diff = now.difference(createdAt);
  final todayStart = DateTime(now.year, now.month, now.day);
  final yesterdayStart = todayStart.subtract(const Duration(days: 1));
  final itemDay = DateTime(createdAt.year, createdAt.month, createdAt.day);

  if (!itemDay.isBefore(todayStart)) {
    if (diff.inMinutes < 1) return 'Baru saja';
    if (diff.inMinutes < 60) return '${diff.inMinutes} menit lalu';
    if (diff.inHours < 24) return '${diff.inHours} jam lalu';
    return 'Hari ini, ${DateFormat('HH:mm', 'id_ID').format(createdAt)} WIB';
  }

  if (!itemDay.isBefore(yesterdayStart)) {
    return 'Kemarin, ${DateFormat('HH:mm', 'id_ID').format(createdAt)} WIB';
  }

  if (diff.inDays < 7 && diff.inDays > 1) {
    return '${diff.inDays} hari lalu • ${DateFormat('d MMM yyyy', 'id_ID').format(createdAt)}';
  }

  return DateFormat('EEEE, d MMMM yyyy', 'id_ID').format(createdAt);
}
