import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/router/app_routes.dart';
import '../../home/data/notification_repository.dart';
import '../../home/data/package_repository.dart';
import '../../home/models/app_notification.dart';
import '../../home/models/mcu_package.dart';
import '../../tracker/models/booking_station.dart';
import '../data/booking_repository.dart';
import '../models/booking_models.dart';

typedef AddNotificationCallback = Future<void> Function({
  required String title,
  required String body,
  String? route,
  NotificationType type,
});

/// State management jadwal slot, alur booking, stream E-Tiket aktif,
/// daftar informasi persiapan, pembatalan booking, dan Live MCU Tracker.
///
/// Memisahkan dua konsep booking:
/// 1. [blockingBooking]: booking yang memblokir pemesanan baru
///    (`booked`, `checkedIn`, `inProgress`, `awaitingValidation`).
/// 2. [activeBooking]: booking yang ditampilkan di Beranda/E-Tiket/Tracker,
///    yaitu [blockingBooking] ATAU booking `published` yang hasilnya belum
///    pernah dibuka oleh pasien. Penanda "sudah dibuka" HANYA menyimpan
///    daftar ID booking di [SharedPreferences] (tidak pernah menyimpan isi hasil).
class BookingProvider extends ChangeNotifier {
  BookingProvider({
    required this.repository,
    this.notificationRepository,
    this.onAddNotification,
  });

  static const String viewedResultIdsStorageKey =
      'mcu_care_viewed_result_ids_v1';

  final BookingRepository repository;
  final NotificationRepository? notificationRepository;
  final AddNotificationCallback? onAddNotification;

  StreamSubscription<BookingRecord?>? _activeBookingSub;
  StreamSubscription<List<BookingStation>>? _trackerSub;
  String? _watchedScopeKey;
  String? _watchedTrackerBookingId;

  BookingRecord? _rawActiveBooking;
  BookingRecord? _lastCreatedBooking;
  Set<String> _viewedResultIds = {};
  bool _viewedIdsLoaded = false;

  List<ScheduleSlot> _slots = const [];
  DateTime? _selectedDate;
  ScheduleSlot? _selectedSlot;

  bool _isLoadingActive = false;
  bool _isLoadingSlots = false;
  bool _isSubmitting = false;
  bool _isCancelling = false;
  String? _activeBookingError;
  String? _slotsError;
  String? _submitError;

  // Daftar informasi persiapan per booking
  String? _prepLoadedBookingId;
  List<PreparationItem> _preparationItems = const [];
  bool _isLoadingPreparation = false;
  String? _preparationError;

  // Live Tracker pos pemeriksaan
  List<BookingStation> _trackerStations = const [];
  bool _isLoadingTracker = false;
  String? _trackerError;

  /// Konsep (1): booking yang memblokir pemesanan baru (`maxActiveBookings`).
  /// Booking `published` TIDAK memblokir pemesanan baru.
  BookingRecord? get blockingBooking {
    final raw = _rawActiveBooking;
    if (raw != null && raw.status.blocksNewBooking) {
      return raw;
    }
    return null;
  }

  /// Konsep (2): booking yang ditampilkan pada Beranda, E-Tiket, dan Tracker.
  /// Mencakup [blockingBooking] ditambah booking `published` yang hasilnya
  /// BELUM dibuka pasien. Setelah detail hasil dibuka, tidak tampil lagi di sini.
  BookingRecord? get activeBooking {
    final raw = _rawActiveBooking;
    if (raw == null) return null;
    if (raw.status.blocksNewBooking) return raw;
    if (raw.status == BookingStatus.published &&
        !_viewedResultIds.contains(raw.id)) {
      return raw;
    }
    return null;
  }

  /// Daftar ID booking hasil yang sudah pernah dibuka (hanya ID, bukan isi hasil).
  Set<String> get viewedResultIds => Set<String>.unmodifiable(_viewedResultIds);

  BookingRecord? get lastCreatedBooking => _lastCreatedBooking;
  List<ScheduleSlot> get slots => _slots;
  DateTime? get selectedDate => _selectedDate;
  ScheduleSlot? get selectedSlot => _selectedSlot;

  bool get isLoadingActive => _isLoadingActive;
  bool get isLoadingSlots => _isLoadingSlots;
  bool get isSubmitting => _isSubmitting;
  bool get isCancelling => _isCancelling;
  String? get activeBookingError => _activeBookingError;
  String? get slotsError => _slotsError;
  String? get submitError => _submitError;

  List<PreparationItem> get preparationItems => _preparationItems;
  bool get isLoadingPreparation => _isLoadingPreparation;
  String? get preparationError => _preparationError;

  List<BookingStation> get trackerStations => _trackerStations;
  bool get isLoadingTracker => _isLoadingTracker;
  String? get trackerError => _trackerError;

  TrackerSnapshot? get trackerSnapshot {
    final booking = activeBooking;
    if (booking == null) return null;
    return TrackerSnapshot(booking: booking, stations: _trackerStations);
  }

  /// Pos aktif saat ini untuk kartu "Booking Aktif" di Beranda.
  BookingStation? get currentTrackerStation => trackerSnapshot?.activeStation;

  /// Daftar tanggal unik (terurut) yang memiliki minimal satu slot.
  List<DateTime> get availableDates {
    final seen = <String>{};
    final result = <DateTime>[];
    for (final slot in _slots) {
      final dateOnly = DateTime(slot.date.year, slot.date.month, slot.date.day);
      final key = '${dateOnly.year}-${dateOnly.month}-${dateOnly.day}';
      if (seen.add(key)) {
        result.add(dateOnly);
      }
    }
    result.sort();
    return result;
  }

  /// Daftar sesi pada [selectedDate] (atau kosong bila belum memilih tanggal).
  List<ScheduleSlot> get slotsForSelectedDate {
    final target = _selectedDate;
    if (target == null) return const [];
    return _slots.where((s) => _isSameDate(s.date, target)).toList();
  }

  /// Tombol "Konfirmasi Booking" hanya aktif bila tanggal & sesi sudah dipilih.
  bool get canConfirm =>
      _selectedDate != null &&
      _selectedSlot != null &&
      !_selectedSlot!.isFull &&
      !_isSubmitting;

  static bool _isSameDate(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  Future<void> _ensureViewedIdsLoaded() async {
    if (_viewedIdsLoaded) return;
    _viewedIdsLoaded = true;
    try {
      final prefs = await SharedPreferences.getInstance();
      final saved = prefs.getStringList(viewedResultIdsStorageKey) ?? const [];
      _viewedResultIds = saved.toSet();
    } catch (_) {
      // Abaikan bila prefs belum tersedia.
    }
  }

  /// Menandai hasil milik [bookingId] telah dibuka oleh pasien.
  /// HANYA menyimpan ID booking di [SharedPreferences] (bukan nilai/isi hasil).
  Future<void> markResultViewed(String bookingId) async {
    await _ensureViewedIdsLoaded();
    if (!_viewedResultIds.add(bookingId)) return;
    notifyListeners();
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setStringList(
        viewedResultIdsStorageKey,
        _viewedResultIds.toList(),
      );
    } catch (_) {
      // Abaikan kegagalan penyimpanan lokal non-kritis.
    }
  }

  Future<void> _emitNotification({
    required String title,
    required String body,
    String? route,
    NotificationType type = NotificationType.general,
  }) async {
    if (onAddNotification != null) {
      await onAddNotification!(
        title: title,
        body: body,
        route: route,
        type: type,
      );
    } else if (notificationRepository != null) {
      await notificationRepository!.addNotification(
        title: title,
        body: body,
        route: route,
        type: type,
      );
    }
  }

  /// Mengikat stream [BookingRepository.watchActiveBooking] agar layar Beranda,
  /// E-Tiket, dan Tracker langsung diperbarui setiap kali status booking berubah.
  void watchActiveBooking({
    required String facilityId,
    required String patientId,
    bool forceReconnect = false,
  }) {
    if (facilityId.isEmpty || patientId.isEmpty) return;
    final scopeKey = '$facilityId::$patientId';
    if (!forceReconnect &&
        _watchedScopeKey == scopeKey &&
        _activeBookingSub != null) {
      return;
    }

    _activeBookingSub?.cancel();
    _watchedScopeKey = scopeKey;
    _isLoadingActive = true;
    _activeBookingError = null;
    notifyListeners();

    _ensureViewedIdsLoaded().then((_) {
      if (_watchedScopeKey != scopeKey) return;
      _activeBookingSub = repository
          .watchActiveBooking(facilityId: facilityId, patientId: patientId)
          .listen(
        (booking) {
          final previousId = _rawActiveBooking?.id;
          _rawActiveBooking = booking;
          _isLoadingActive = false;
          _activeBookingError = null;
          if (booking == null || booking.id != previousId) {
            _prepLoadedBookingId = null;
            _preparationItems = const [];
            _preparationError = null;
          }
          _syncTrackerSubscription(booking);
          notifyListeners();
        },
        onError: (Object err) {
          _isLoadingActive = false;
          _activeBookingError = err.toString().replaceFirst('Exception: ', '');
          notifyListeners();
        },
      );
    });
  }

  void _syncTrackerSubscription(
    BookingRecord? booking, {
    bool forceReconnect = false,
  }) {
    if (booking == null) {
      _trackerSub?.cancel();
      _trackerSub = null;
      _watchedTrackerBookingId = null;
      _trackerStations = const [];
      _isLoadingTracker = false;
      _trackerError = null;
      return;
    }

    if (!forceReconnect &&
        _watchedTrackerBookingId == booking.id &&
        _trackerSub != null) {
      return;
    }

    _trackerSub?.cancel();
    _watchedTrackerBookingId = booking.id;
    _isLoadingTracker = true;
    _trackerError = null;

    _trackerSub = repository.watchTracker(booking.id).listen(
      (stations) {
        _trackerStations = stations;
        _isLoadingTracker = false;
        _trackerError = null;
        notifyListeners();
      },
      onError: (Object err) {
        _isLoadingTracker = false;
        _trackerError = err.toString().replaceFirst('Exception: ', '');
        notifyListeners();
      },
    );
  }

  /// Menghubungkan ulang stream tracker saat terjadi error.
  void reconnectTracker() {
    _syncTrackerSubscription(_rawActiveBooking, forceReconnect: true);
    notifyListeners();
  }

  Future<void> loadActiveBooking({
    required String facilityId,
    required String patientId,
  }) async {
    await _ensureViewedIdsLoaded();
    watchActiveBooking(facilityId: facilityId, patientId: patientId);
    _isLoadingActive = true;
    _activeBookingError = null;
    notifyListeners();

    try {
      _rawActiveBooking = await repository.getActiveBooking(
        facilityId: facilityId,
        patientId: patientId,
      );
      _syncTrackerSubscription(_rawActiveBooking);
    } catch (e) {
      _activeBookingError = e.toString().replaceFirst('Exception: ', '');
    } finally {
      _isLoadingActive = false;
      notifyListeners();
    }
  }

  /// Memuat daftar informasi persiapan untuk booking aktif.
  Future<void> loadPreparation({
    required BookingRecord booking,
    required PackageRepository packageRepository,
    bool forceReload = false,
  }) async {
    if (!forceReload &&
        _prepLoadedBookingId == booking.id &&
        _preparationItems.isNotEmpty) {
      return;
    }

    _isLoadingPreparation = true;
    _preparationError = null;
    notifyListeners();

    try {
      final items = await packageRepository.getPreparation(booking.packageId);
      _prepLoadedBookingId = booking.id;
      _preparationItems = items;
    } catch (e) {
      _preparationError = e.toString().replaceFirst('Exception: ', '');
    } finally {
      _isLoadingPreparation = false;
      notifyListeners();
    }
  }

  /// Mempersiapkan form booking: reset pilihan tanggal/sesi, cek booking yang
  /// MEMBLOKIR (bukan `published`), lalu muat slot 14 hari bila boleh memesan.
  Future<void> prepareBookingForm({
    required String facilityId,
    required String patientId,
  }) async {
    await _ensureViewedIdsLoaded();
    watchActiveBooking(facilityId: facilityId, patientId: patientId);
    _selectedDate = null;
    _selectedSlot = null;
    _slotsError = null;
    _submitError = null;
    _isLoadingSlots = true;
    notifyListeners();

    try {
      final blocking = await repository.getBlockingBooking(
        facilityId: facilityId,
        patientId: patientId,
      );
      if (blocking != null) {
        _rawActiveBooking = blocking;
        _syncTrackerSubscription(blocking);
      } else {
        _slots = await repository.getAvailableSlots(
          facilityId: facilityId,
          days: 14,
        );
      }
    } catch (e) {
      _slotsError = e.toString().replaceFirst('Exception: ', '');
    } finally {
      _isLoadingSlots = false;
      notifyListeners();
    }
  }

  Future<void> reloadSlots(String facilityId) async {
    _isLoadingSlots = true;
    _slotsError = null;
    notifyListeners();

    try {
      _slots = await repository.getAvailableSlots(
        facilityId: facilityId,
        days: 14,
      );
      _selectedSlot = null;
    } catch (e) {
      _slotsError = e.toString().replaceFirst('Exception: ', '');
    } finally {
      _isLoadingSlots = false;
      notifyListeners();
    }
  }

  void selectDate(DateTime date) {
    final normalized = DateTime(date.year, date.month, date.day);
    if (_selectedDate != null && _isSameDate(_selectedDate!, normalized)) {
      return;
    }
    _selectedDate = normalized;
    _selectedSlot = null;
    _submitError = null;
    notifyListeners();
  }

  void selectSlot(ScheduleSlot slot) {
    if (slot.isFull) return;
    _selectedSlot = slot;
    _submitError = null;
    notifyListeners();
  }

  /// Mengirim konfirmasi booking.
  Future<BookingRecord> confirmBooking({
    required String facilityId,
    required String patientId,
    required McuPackage package,
  }) async {
    final slot = _selectedSlot;
    if (slot == null || _selectedDate == null) {
      throw StateError('Tanggal dan sesi wajib dipilih terlebih dahulu.');
    }

    _isSubmitting = true;
    _submitError = null;
    notifyListeners();

    try {
      final created = await repository.createBooking(
        facilityId: facilityId,
        patientId: patientId,
        package: package,
        slot: slot,
      );
      _rawActiveBooking = created;
      _lastCreatedBooking = created;
      _syncTrackerSubscription(created);
      await _emitNotification(
        title: 'Booking MCU Terjadwal',
        body:
            'Kode ${created.bookingCode} untuk ${created.packageName} (${created.sessionLabel}). Pembayaran dilakukan di klinik.',
      );
      return created;
    } on SlotFullException {
      _selectedSlot = null;
      _slots = await repository.getAvailableSlots(
        facilityId: facilityId,
        days: 14,
      );
      rethrow;
    } on ActiveBookingExistsException catch (e) {
      _rawActiveBooking = e.activeBooking;
      rethrow;
    } catch (e) {
      _submitError = e.toString().replaceFirst('Exception: ', '');
      rethrow;
    } finally {
      _isSubmitting = false;
      notifyListeners();
    }
  }

  /// Membatalkan booking aktif saat ini dengan alasan [reason].
  Future<BookingRecord> cancelActiveBooking({required String reason}) async {
    final current = activeBooking;
    if (current == null) {
      throw const BookingCancellationNotAllowedException(
        'Tidak ada booking aktif untuk dibatalkan.',
      );
    }

    _isCancelling = true;
    notifyListeners();

    try {
      final cancelled = await repository.cancelBooking(
        bookingId: current.id,
        reason: reason,
      );
      _rawActiveBooking = null;
      _prepLoadedBookingId = null;
      _preparationItems = const [];
      _syncTrackerSubscription(null);
      await _emitNotification(
        title: 'Booking MCU Dibatalkan',
        body:
            'Booking ${cancelled.bookingCode} (${cancelled.packageName}) telah dibatalkan.',
      );
      return cancelled;
    } finally {
      _isCancelling = false;
      notifyListeners();
    }
  }

  /// Khusus `/dev/tools`: mencatat pembayaran loket (`pending` -> `paid`).
  Future<BookingRecord?> recordActiveBookingPaymentDev() async {
    final current = activeBooking;
    if (current == null) return null;
    final updated = await repository.recordPaymentDev(current.id);
    if (updated != null) {
      _rawActiveBooking = updated;
      notifyListeners();
    }
    return updated;
  }

  /// Khusus `/dev/tools`: simulasi check-in booking aktif (`booked` -> `checkedIn`).
  Future<BookingRecord?> checkInActiveBookingDev() async {
    final current = activeBooking;
    if (current == null) return null;
    final updated = await repository.updateBookingStatusDev(
      current.id,
      BookingStatus.checkedIn,
    );
    if (updated != null) {
      _rawActiveBooking = updated;
      _syncTrackerSubscription(updated);
      notifyListeners();
    }
    return updated;
  }

  /// Khusus `/dev/tools`: mulai pos aktif (`waiting` -> `inProgress`) + kirim notifikasi "Giliran Anda".
  Future<BookingStation> startActiveStationDev() async {
    final current = activeBooking;
    if (current == null) {
      throw const InvalidTrackerTransitionException(
        'Tidak ada booking aktif.',
      );
    }
    final started = await repository.startActiveStationDev(current.id);
    await _emitNotification(
      title: 'Giliran Anda',
      body: 'Giliran Anda: menuju ${started.stationName} (${started.room})',
      type: NotificationType.stationTurn,
    );
    return started;
  }

  /// Khusus `/dev/tools`: selesaikan pos aktif (`inProgress` -> `done`).
  /// Jika semua pos selesai -> kirim notifikasi menunggu validasi dokter.
  Future<BookingRecord> completeActiveStationDev() async {
    final current = activeBooking;
    if (current == null) {
      throw const InvalidTrackerTransitionException(
        'Tidak ada booking aktif.',
      );
    }
    final updated = await repository.completeActiveStationDev(current.id);
    if (updated.status == BookingStatus.awaitingValidation) {
      await _emitNotification(
        title: 'Pemeriksaan Selesai',
        body: 'Pemeriksaan selesai. Menunggu validasi dokter.',
      );
    }
    return updated;
  }

  /// Khusus `/dev/tools`: lewati pos aktif (`-> skipped`).
  Future<BookingRecord> skipActiveStationDev() async {
    final current = activeBooking;
    if (current == null) {
      throw const InvalidTrackerTransitionException(
        'Tidak ada booking aktif.',
      );
    }
    final updated = await repository.skipActiveStationDev(current.id);
    if (updated.status == BookingStatus.awaitingValidation) {
      await _emitNotification(
        title: 'Pemeriksaan Selesai',
        body: 'Pemeriksaan selesai. Menunggu validasi dokter.',
      );
    }
    return updated;
  }

  /// Khusus `/dev/tools`: atur jumlah antrean di depan pos aktif.
  Future<BookingStation> setActiveStationQueueAheadDev(int queueAhead) async {
    final current = activeBooking;
    if (current == null) {
      throw const InvalidTrackerTransitionException(
        'Tidak ada booking aktif.',
      );
    }
    return repository.setActiveStationQueueAheadDev(current.id, queueAhead);
  }

  /// Khusus `/dev/tools`: validasi dokter (`awaitingValidation` -> `published`).
  /// Mengirim notifikasi hasil siap yang membawa rute `/results/{bookingId}`.
  Future<BookingRecord> validateDoctorDev() async {
    final current = activeBooking;
    if (current == null) {
      throw const InvalidTrackerTransitionException(
        'Tidak ada booking aktif.',
      );
    }
    final updated = await repository.validateDoctorDev(current.id);
    if (updated.status == BookingStatus.published) {
      await _emitNotification(
        title: 'Hasil MCU Siap',
        body: 'Hasil MCU Anda sudah siap.',
        route: AppRoutes.resultDetailLocation(updated.id),
        type: NotificationType.resultPublished,
      );
    }
    return updated;
  }

  Future<BookingRecord?> findBookingById(String bookingId) async {
    if (_lastCreatedBooking?.id == bookingId) return _lastCreatedBooking;
    if (_rawActiveBooking?.id == bookingId) return _rawActiveBooking;
    return repository.getBookingById(bookingId);
  }

  /// Menghapus seluruh state dan penanda lokal milik sesi pasien
  /// (mis. saat keluar akun, ganti klinik, atau hapus akun) tanpa menghapus
  /// data riwayat di sisi repository.
  Future<void> clearLocalUserData() async {
    _activeBookingSub?.cancel();
    _activeBookingSub = null;
    _watchedScopeKey = null;
    _rawActiveBooking = null;
    _lastCreatedBooking = null;
    _viewedResultIds = {};
    _viewedIdsLoaded = false;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(viewedResultIdsStorageKey);
    } catch (_) {
      // Abaikan bila prefs belum tersedia.
    }
    _slots = const [];
    _selectedDate = null;
    _selectedSlot = null;
    _activeBookingError = null;
    _slotsError = null;
    _submitError = null;
    _prepLoadedBookingId = null;
    _preparationItems = const [];
    _preparationError = null;
    _syncTrackerSubscription(null);
    notifyListeners();
  }

  Future<void> resetAll() async {
    await repository.resetMockData();
    _rawActiveBooking = null;
    _lastCreatedBooking = null;
    _viewedResultIds = {};
    _viewedIdsLoaded = true;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(viewedResultIdsStorageKey);
    } catch (_) {
      // Abaikan bila prefs belum tersedia.
    }
    _slots = const [];
    _selectedDate = null;
    _selectedSlot = null;
    _activeBookingError = null;
    _slotsError = null;
    _submitError = null;
    _prepLoadedBookingId = null;
    _preparationItems = const [];
    _preparationError = null;
    _syncTrackerSubscription(null);
    notifyListeners();
  }

  @override
  void dispose() {
    _trackerSub?.cancel();
    _activeBookingSub?.cancel();
    super.dispose();
  }
}
