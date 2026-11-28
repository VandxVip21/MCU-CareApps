import 'package:flutter/foundation.dart';

import '../data/notification_repository.dart';
import '../models/app_notification.dart';

/// State management notifikasi pasien.
class NotificationProvider extends ChangeNotifier {
  NotificationProvider({required this.repository});

  final NotificationRepository repository;

  List<AppNotification> _items = const [];
  bool _isLoading = false;
  String? _errorMessage;

  List<AppNotification> get items => _items;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  int get unreadCount => _items.where((n) => !n.isRead).length;

  Future<void> loadNotifications({
    required String facilityId,
    required String patientId,
  }) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      _items = await repository.getNotifications(
        facilityId: facilityId,
        patientId: patientId,
      );
    } catch (e) {
      _errorMessage = e.toString().replaceFirst('Exception: ', '');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Menambahkan notifikasi baru ke repository sekaligus memperbarui state
  /// agar titik belum dibaca pada lonceng Beranda langsung muncul.
  Future<void> addLocalNotification({
    required String title,
    required String body,
    String? route,
    NotificationType type = NotificationType.general,
  }) async {
    await repository.addNotification(
      title: title,
      body: body,
      route: route,
      type: type,
    );
    final latest = await repository.getNotifications(
      facilityId: '',
      patientId: '',
    );
    _items = latest;
    notifyListeners();
  }

  Future<void> markAsRead(String id) async {
    await repository.markAsRead(id);
    _items = _items
        .map((n) => n.id == id ? n.copyWith(isRead: true) : n)
        .toList();
    notifyListeners();
  }

  Future<void> markAllRead() async {
    await repository.markAllRead();
    _items = _items.map((n) => n.copyWith(isRead: true)).toList();
    notifyListeners();
  }

  void clearLocalState() {
    _items = const [];
    _errorMessage = null;
    notifyListeners();
  }

  Future<void> resetAll() async {
    await repository.resetMockData();
    _items = const [];
    _errorMessage = null;
    notifyListeners();
  }
}
