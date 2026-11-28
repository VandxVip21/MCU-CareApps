import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/config/app_config.dart';
import '../../../core/utils/app_clock.dart';
import '../../home/models/mcu_package.dart';
import '../../tracker/models/booking_station.dart';
import '../models/booking_models.dart';
import 'booking_repository.dart';

/// Implementasi mock [BookingRepository] dengan aturan bisnis produksi:
/// - 14 hari ke depan (hanya tanggal operasional yang memiliki slot)
/// - 1 booking aktif per pasien per klinik ([ActiveBookingExistsException])
/// - Validasi kuota sesi ([SlotFullException])
/// - Stream real-time [watchActiveBooking] dan [watchTracker]
/// - Pembatalan hanya dari `booked` atau `checkedIn`, mengembalikan kuota, dan
///   menghormati [cancelCutoffHours]
/// - Perpindahan pos tracker mematuhi urutan ketat ([InvalidTrackerTransitionException])
/// - Persistensi lokal via [SharedPreferences] (dibersihkan oleh [resetMockData])
class MockBookingRepository implements BookingRepository {
  MockBookingRepository({
    this.simulatedDelay = const Duration(milliseconds: 220),
    AppClock? clock,
    this.cancelCutoffHours = AppConfig.cancelCutoffHours,
  }) : _clock = clock ?? systemClock {
    _seedSlots();
  }

  static const String _bookingsStorageKey = 'mcu_care_mock_bookings_v1';
  static const String _stationsStorageKey = 'mcu_care_mock_stations_v1';

  final Duration simulatedDelay;
  final AppClock _clock;

  /// Batas waktu minimum (jam) sebelum sesi untuk pembatalan.
  /// Default mengambil [AppConfig.cancelCutoffHours] (0 = tanpa batas waktu).
  final int cancelCutoffHours;

  final List<ScheduleSlot> _slots = [];
  final List<BookingRecord> _bookings = [];
  final Map<String, List<BookingStation>> _stationsByBooking = {};
  final StreamController<void> _changeController =
      StreamController<void>.broadcast();
  final Random _random = Random();
  int _sequence = 1;
  bool _hydrated = false;
  bool _simulateTrackerError = false;

  // DATA CONTOH
  static const List<({String label, int capacity, int defaultBooked})>
      _sessionTemplates = [
    (label: '07:30 – 08:30', capacity: 10, defaultBooked: 8), // Sisa 2
    (label: '08:30 – 09:30', capacity: 10, defaultBooked: 4), // Tersedia
    (label: '09:30 – 10:30', capacity: 10, defaultBooked: 10), // Penuh
    (label: '10:30 – 11:30', capacity: 10, defaultBooked: 9), // Sisa 1
    (label: '13:00 – 14:00', capacity: 10, defaultBooked: 3), // Tersedia
  ];

  // DATA CONTOH ruangan & durasi rata-rata per indeks pos
  static const List<({String room, String prefix, int avgMinutes, int initialQueue})>
      _stationDefaults = [
    (room: 'Ruang Tanda Vital Lt. 1', prefix: 'A', avgMinutes: 10, initialQueue: 2),
    (room: 'Lab Klinik Lt. 1', prefix: 'B', avgMinutes: 15, initialQueue: 1),
    (room: 'Radiologi Lt. 2', prefix: 'C', avgMinutes: 20, initialQueue: 3),
    (room: 'Ruang Dokter MCU Lt. 2', prefix: 'D', avgMinutes: 15, initialQueue: 0),
  ];

  void setSimulateTrackerError(bool enabled) {
    _simulateTrackerError = enabled;
    _notifyChanged();
  }

  void _seedSlots() {
    _slots.clear();
    final now = _clock();
    final start = DateTime(now.year, now.month, now.day).add(
      const Duration(days: 1),
    );

    for (var dayOffset = 0; dayOffset < 14; dayOffset++) {
      final date = start.add(Duration(days: dayOffset));
      // Klinik tutup hari Minggu -> hanya tanggal yang punya slot dimasukkan.
      if (date.weekday == DateTime.sunday) continue;

      final dateKey = DateFormat('yyyyMMdd').format(date);
      for (var s = 0; s < _sessionTemplates.length; s++) {
        final tpl = _sessionTemplates[s];
        final booked = (dayOffset > 0 && s == 2)
            ? (dayOffset.isEven ? 10 : 7)
            : tpl.defaultBooked;
        _slots.add(
          ScheduleSlot(
            id: 'slot_${dateKey}_$s',
            facilityId: 'fac-sentra-01',
            date: date,
            sessionLabel: tpl.label,
            capacity: tpl.capacity,
            bookedCount: booked,
          ),
        );
      }
    }
  }

  List<BookingStation> _buildStationsForBooking({
    required String bookingId,
    required List<PackageStationGroup> packageStations,
    required int seqNumber,
  }) {
    final queueNum = (seqNumber % 90 + 1).toString().padLeft(2, '0');
    if (packageStations.isEmpty) {
      return List.generate(_stationDefaults.length, (i) {
        final d = _stationDefaults[i];
        return BookingStation(
          id: 'st_${bookingId}_${i + 1}',
          bookingId: bookingId,
          order: i + 1,
          stationName: 'Pos Pemeriksaan ${i + 1}',
          room: d.room,
          queueNo: '${d.prefix}-$queueNum',
          status: StationStatus.waiting,
          avgMinutes: d.avgMinutes,
          queueAhead: d.initialQueue,
        );
      });
    }

    return List.generate(packageStations.length, (i) {
      final group = packageStations[i];
      final d = _stationDefaults[i % _stationDefaults.length];
      return BookingStation(
        id: 'st_${bookingId}_${group.order}',
        bookingId: bookingId,
        order: group.order,
        stationName: group.stationName,
        room: d.room,
        queueNo: '${d.prefix}-$queueNum',
        status: StationStatus.waiting,
        avgMinutes: d.avgMinutes,
        queueAhead: d.initialQueue,
      );
    });
  }

  List<BookingStation> _ensureStationsForBooking(String bookingId) {
    final existing = _stationsByBooking[bookingId];
    if (existing != null && existing.isNotEmpty) {
      return existing;
    }
    final seeded = _buildStationsForBooking(
      bookingId: bookingId,
      packageStations: const [
        PackageStationGroup(
          order: 1,
          stationName: 'Pendaftaran & Tanda Vital',
          items: [],
        ),
        PackageStationGroup(
          order: 2,
          stationName: 'Laboratorium Darah & Urine',
          items: [],
        ),
        PackageStationGroup(
          order: 3,
          stationName: 'Radiologi & Jantung',
          items: [],
        ),
        PackageStationGroup(
          order: 4,
          stationName: 'Pemeriksaan Fisik & Review Dokter',
          items: [],
        ),
      ],
      seqNumber: 1,
    );
    _stationsByBooking[bookingId] = seeded;
    return seeded;
  }

  Future<void> _ensureHydrated() async {
    if (_hydrated) return;
    _hydrated = true;

    try {
      final prefs = await SharedPreferences.getInstance();
      final rawBookings = prefs.getString(_bookingsStorageKey);
      if (rawBookings != null && rawBookings.isNotEmpty) {
        final decoded = jsonDecode(rawBookings);
        if (decoded is List) {
          _bookings.clear();
          for (final item in decoded) {
            if (item is Map<String, dynamic>) {
              final booking = BookingRecord.fromJson(item);
              _bookings.add(booking);
              if (booking.status.isActive) {
                final slotIdx =
                    _slots.indexWhere((s) => s.id == booking.slotId);
                if (slotIdx != -1) {
                  final slot = _slots[slotIdx];
                  _slots[slotIdx] = slot.copyWith(
                    bookedCount: (slot.bookedCount + 1).clamp(0, slot.capacity),
                  );
                }
              }
            }
          }
          _sequence = _bookings.length + 1;
        }
      }

      final rawStations = prefs.getString(_stationsStorageKey);
      if (rawStations != null && rawStations.isNotEmpty) {
        final decoded = jsonDecode(rawStations);
        if (decoded is Map<String, dynamic>) {
          _stationsByBooking.clear();
          decoded.forEach((bookingId, list) {
            if (list is List) {
              _stationsByBooking[bookingId] = list
                  .whereType<Map<String, dynamic>>()
                  .map(BookingStation.fromJson)
                  .toList()
                ..sort((a, b) => a.order.compareTo(b.order));
            }
          });
        }
      }
    } catch (_) {
      // Abaikan data lokal rusak; gunakan kondisi awal.
    }
  }

  Future<void> _persistState() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final encodedBookings =
          jsonEncode(_bookings.map((b) => b.toJson()).toList());
      await prefs.setString(_bookingsStorageKey, encodedBookings);

      final encodedStations = jsonEncode(
        _stationsByBooking.map(
          (k, v) => MapEntry(k, v.map((s) => s.toJson()).toList()),
        ),
      );
      await prefs.setString(_stationsStorageKey, encodedStations);
    } catch (_) {
      // Abaikan bila gagal menulis prefs di lingkungan terbatas.
    }
  }

  void _notifyChanged() {
    if (!_changeController.isClosed) {
      _changeController.add(null);
    }
  }

  Future<void> _delay() async {
    if (simulatedDelay > Duration.zero) {
      await Future<void>.delayed(simulatedDelay);
    }
  }

  BookingRecord? _findBlockingBookingSync({
    required String facilityId,
    required String patientId,
  }) {
    for (final booking in _bookings.reversed) {
      if (booking.facilityId == facilityId &&
          booking.patientId == patientId &&
          booking.status.blocksNewBooking) {
        return booking;
      }
    }
    return null;
  }

  BookingRecord? _findActiveBookingSync({
    required String facilityId,
    required String patientId,
  }) {
    // 1. Prioritaskan booking yang sedang berjalan / memblokir pemesanan baru.
    final blocking = _findBlockingBookingSync(
      facilityId: facilityId,
      patientId: patientId,
    );
    if (blocking != null) return blocking;

    // 2. Bila tidak ada, kembalikan booking published terbaru (provider yang
    //    memfilter apakah hasilnya sudah pernah dibuka oleh pasien).
    for (final booking in _bookings.reversed) {
      if (booking.facilityId == facilityId &&
          booking.patientId == patientId &&
          booking.status == BookingStatus.published) {
        return booking;
      }
    }
    return null;
  }

  /// Menghasilkan token QR opak tanpa NIK, nama, atau data pribadi pasien.
  String _generateOpaqueQrToken(int seq) {
    const chars = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
    final randomPart = List.generate(
      12,
      (_) => chars[_random.nextInt(chars.length)],
    ).join();
    final seqPart = seq.toString().padLeft(4, '0');
    return 'QRT-$randomPart-$seqPart';
  }

  @override
  Future<List<ScheduleSlot>> getAvailableSlots({
    required String facilityId,
    DateTime? fromDate,
    int days = 14,
  }) async {
    await _ensureHydrated();
    await _delay();
    if (_slots.isEmpty) {
      _seedSlots();
    }
    return List<ScheduleSlot>.unmodifiable(
      _slots.where((s) => s.facilityId == facilityId || facilityId.isEmpty),
    );
  }

  @override
  Future<BookingRecord?> getActiveBooking({
    required String facilityId,
    required String patientId,
  }) async {
    await _ensureHydrated();
    await _delay();
    return _findActiveBookingSync(facilityId: facilityId, patientId: patientId);
  }

  @override
  Future<BookingRecord?> getBlockingBooking({
    required String facilityId,
    required String patientId,
  }) async {
    await _ensureHydrated();
    await _delay();
    return _findBlockingBookingSync(
      facilityId: facilityId,
      patientId: patientId,
    );
  }

  @override
  Future<List<BookingRecord>> getPublishedBookings({
    required String facilityId,
    required String patientId,
  }) async {
    await _ensureHydrated();
    return _bookings
        .where(
          (b) =>
              (b.facilityId == facilityId || facilityId.isEmpty) &&
              (b.patientId == patientId || patientId.isEmpty) &&
              b.status == BookingStatus.published,
        )
        .toList();
  }

  @override
  Stream<BookingRecord?> watchActiveBooking({
    required String facilityId,
    required String patientId,
  }) async* {
    await _ensureHydrated();
    yield _findActiveBookingSync(facilityId: facilityId, patientId: patientId);
    await for (final _ in _changeController.stream) {
      yield _findActiveBookingSync(
        facilityId: facilityId,
        patientId: patientId,
      );
    }
  }

  @override
  Stream<List<BookingStation>> watchTracker(String bookingId) async* {
    // Saat backend: diganti polling berkala atau SSE/WebSocket di balik
    // repository; layar tidak berubah.
    await _ensureHydrated();
    if (_simulateTrackerError) {
      throw Exception('Gagal memuat data antrean tracker. Coba lagi.');
    }
    yield List<BookingStation>.unmodifiable(
      _ensureStationsForBooking(bookingId),
    );
    await for (final _ in _changeController.stream) {
      if (_simulateTrackerError) {
        throw Exception('Gagal memuat data antrean tracker. Coba lagi.');
      }
      yield List<BookingStation>.unmodifiable(
        _ensureStationsForBooking(bookingId),
      );
    }
  }

  @override
  Future<BookingRecord?> getBookingById(String bookingId) async {
    await _ensureHydrated();
    await _delay();
    for (final booking in _bookings) {
      if (booking.id == bookingId) return booking;
    }
    return null;
  }

  @override
  Future<BookingRecord> createBooking({
    required String facilityId,
    required String patientId,
    required McuPackage package,
    required ScheduleSlot slot,
  }) async {
    await _ensureHydrated();
    await _delay();

    // Hanya booking berstatus booked/checkedIn/inProgress/awaitingValidation
    // yang memblokir pemesanan baru. Booking published TIDAK memblokir.
    final existingBlocking = _findBlockingBookingSync(
      facilityId: facilityId,
      patientId: patientId,
    );
    if (existingBlocking != null) {
      throw ActiveBookingExistsException(existingBlocking);
    }

    final slotIndex = _slots.indexWhere((s) => s.id == slot.id);
    if (slotIndex == -1) {
      throw const SlotFullException('Sesi jadwal tidak ditemukan.');
    }

    final currentSlot = _slots[slotIndex];
    if (currentSlot.isFull) {
      throw const SlotFullException();
    }

    _slots[slotIndex] = currentSlot.copyWith(
      bookedCount: currentSlot.bookedCount + 1,
    );

    final now = _clock();
    final seqNumber = _sequence;
    final seq = seqNumber.toString().padLeft(3, '0');
    _sequence += 1;
    final dateCode = DateFormat('yyMMdd').format(currentSlot.date);

    final bookingId = 'bkg_${now.millisecondsSinceEpoch}_$seq';
    final record = BookingRecord(
      id: bookingId,
      bookingCode: 'MCU-$dateCode-$seq',
      qrToken: _generateOpaqueQrToken(seqNumber),
      facilityId: facilityId,
      patientId: patientId,
      packageId: package.id,
      packageName: package.name,
      slotId: currentSlot.id,
      date: currentSlot.date,
      sessionLabel: currentSlot.sessionLabel,
      totalPrice: package.price,
      fastingHours: package.fastingHours,
      status: BookingStatus.booked,
      paymentStatus: PaymentStatus.pending,
      createdAt: now,
    );

    _bookings.add(record);
    _stationsByBooking[bookingId] = _buildStationsForBooking(
      bookingId: bookingId,
      packageStations: package.stations,
      seqNumber: seqNumber,
    );
    await _persistState();
    _notifyChanged();
    return record;
  }

  @override
  Future<BookingRecord> cancelBooking({
    required String bookingId,
    required String reason,
  }) async {
    await _ensureHydrated();
    await _delay();

    final idx = _bookings.indexWhere((b) => b.id == bookingId);
    if (idx == -1) {
      throw const BookingCancellationNotAllowedException(
        'Data booking tidak ditemukan.',
      );
    }

    final booking = _bookings[idx];
    if (!booking.status.canCancelAtRepository) {
      throw const BookingCancellationNotAllowedException();
    }

    // Cek kebijakan batas waktu pembatalan (cancelCutoffHours).
    if (cancelCutoffHours > 0) {
      final now = _clock();
      final remaining = booking.sessionStartDateTime.difference(now);
      if (remaining < Duration(hours: cancelCutoffHours)) {
        throw CancellationTooLateException(cutoffHours: cancelCutoffHours);
      }
    }

    // Kembalikan kuota slot.
    final slotIdx = _slots.indexWhere((s) => s.id == booking.slotId);
    if (slotIdx != -1) {
      final slot = _slots[slotIdx];
      _slots[slotIdx] = slot.copyWith(
        bookedCount: (slot.bookedCount - 1).clamp(0, slot.capacity),
      );
    }

    final updated = booking.copyWith(
      status: BookingStatus.cancelled,
      cancelReason: reason.trim(),
      cancelledAt: _clock(),
    );
    _bookings[idx] = updated;

    await _persistState();
    _notifyChanged();
    return updated;
  }

  @override
  Future<BookingRecord?> recordPaymentDev(String bookingId) async {
    await _ensureHydrated();
    final idx = _bookings.indexWhere((b) => b.id == bookingId);
    if (idx == -1) return null;

    final updated = _bookings[idx].copyWith(paymentStatus: PaymentStatus.paid);
    _bookings[idx] = updated;
    await _persistState();
    _notifyChanged();
    return updated;
  }

  @override
  Future<BookingRecord?> updateBookingStatusDev(
    String bookingId,
    BookingStatus status,
  ) async {
    await _ensureHydrated();
    final idx = _bookings.indexWhere((b) => b.id == bookingId);
    if (idx == -1) return null;

    if (status == BookingStatus.checkedIn) {
      _ensureStationsForBooking(bookingId);
    }

    final updated = _bookings[idx].copyWith(status: status);
    _bookings[idx] = updated;
    await _persistState();
    _notifyChanged();
    return updated;
  }

  @override
  Future<BookingStation> startActiveStationDev(String bookingId) async {
    await _ensureHydrated();
    final bookingIdx = _bookings.indexWhere((b) => b.id == bookingId);
    if (bookingIdx == -1) {
      throw const InvalidTrackerTransitionException(
        'Booking tidak ditemukan.',
      );
    }
    final booking = _bookings[bookingIdx];
    if (booking.status != BookingStatus.checkedIn &&
        booking.status != BookingStatus.inProgress) {
      throw const InvalidTrackerTransitionException(
        'Pos hanya dapat dimulai setelah pasien check-in.',
      );
    }

    final stations = List<BookingStation>.from(
      _ensureStationsForBooking(bookingId),
    );
    final activeIdx = stations.indexWhere((s) => s.status.isActive);
    if (activeIdx == -1) {
      throw const InvalidTrackerTransitionException(
        'Seluruh pos pemeriksaan sudah selesai.',
      );
    }
    final active = stations[activeIdx];
    if (active.status != StationStatus.waiting) {
      throw const InvalidTrackerTransitionException(
        'Pos aktif sedang diperiksa. Selesaikan pos terlebih dahulu.',
      );
    }

    final started = active.copyWith(
      status: StationStatus.inProgress,
      queueAhead: 0,
      startedAt: _clock(),
    );
    stations[activeIdx] = started;
    _stationsByBooking[bookingId] = stations;

    if (booking.status == BookingStatus.checkedIn) {
      _bookings[bookingIdx] = booking.copyWith(
        status: BookingStatus.inProgress,
      );
    }

    await _persistState();
    _notifyChanged();
    return started;
  }

  @override
  Future<BookingRecord> completeActiveStationDev(String bookingId) async {
    await _ensureHydrated();
    final bookingIdx = _bookings.indexWhere((b) => b.id == bookingId);
    if (bookingIdx == -1) {
      throw const InvalidTrackerTransitionException(
        'Booking tidak ditemukan.',
      );
    }
    final booking = _bookings[bookingIdx];
    if (booking.status != BookingStatus.inProgress) {
      throw const InvalidTrackerTransitionException(
        'Mulai pos aktif terlebih dahulu sebelum menyelesaikannya.',
      );
    }

    final stations = List<BookingStation>.from(
      _ensureStationsForBooking(bookingId),
    );
    final activeIdx = stations.indexWhere((s) => s.status.isActive);
    if (activeIdx == -1 || stations[activeIdx].status != StationStatus.inProgress) {
      throw const InvalidTrackerTransitionException(
        'Pos aktif belum dimulai. Tekan "Mulai pos aktif" terlebih dahulu.',
      );
    }

    stations[activeIdx] = stations[activeIdx].copyWith(
      status: StationStatus.done,
      finishedAt: _clock(),
    );
    _stationsByBooking[bookingId] = stations;

    final allCompleted = stations.every((s) => s.status.isCompleted);
    final updatedBooking = allCompleted
        ? booking.copyWith(status: BookingStatus.awaitingValidation)
        : booking;
    _bookings[bookingIdx] = updatedBooking;

    await _persistState();
    _notifyChanged();
    return updatedBooking;
  }

  @override
  Future<BookingRecord> skipActiveStationDev(String bookingId) async {
    await _ensureHydrated();
    final bookingIdx = _bookings.indexWhere((b) => b.id == bookingId);
    if (bookingIdx == -1) {
      throw const InvalidTrackerTransitionException(
        'Booking tidak ditemukan.',
      );
    }
    final booking = _bookings[bookingIdx];
    if (booking.status != BookingStatus.checkedIn &&
        booking.status != BookingStatus.inProgress) {
      throw const InvalidTrackerTransitionException(
        'Pos hanya dapat dilewati saat pemeriksaan berlangsung.',
      );
    }

    final stations = List<BookingStation>.from(
      _ensureStationsForBooking(bookingId),
    );
    final activeIdx = stations.indexWhere((s) => s.status.isActive);
    if (activeIdx == -1) {
      throw const InvalidTrackerTransitionException(
        'Tidak ada pos aktif yang dapat dilewati.',
      );
    }

    stations[activeIdx] = stations[activeIdx].copyWith(
      status: StationStatus.skipped,
      finishedAt: _clock(),
    );
    _stationsByBooking[bookingId] = stations;

    final allCompleted = stations.every((s) => s.status.isCompleted);
    final updatedBooking = allCompleted
        ? booking.copyWith(status: BookingStatus.awaitingValidation)
        : (booking.status == BookingStatus.checkedIn
            ? booking.copyWith(status: BookingStatus.inProgress)
            : booking);
    _bookings[bookingIdx] = updatedBooking;

    await _persistState();
    _notifyChanged();
    return updatedBooking;
  }

  @override
  Future<BookingStation> setActiveStationQueueAheadDev(
    String bookingId,
    int queueAhead,
  ) async {
    await _ensureHydrated();
    final bookingIdx = _bookings.indexWhere((b) => b.id == bookingId);
    if (bookingIdx == -1) {
      throw const InvalidTrackerTransitionException(
        'Booking tidak ditemukan.',
      );
    }
    final booking = _bookings[bookingIdx];
    if (booking.status != BookingStatus.checkedIn &&
        booking.status != BookingStatus.inProgress) {
      throw const InvalidTrackerTransitionException(
        'Antrean hanya dapat diatur setelah check-in.',
      );
    }

    final stations = List<BookingStation>.from(
      _ensureStationsForBooking(bookingId),
    );
    final activeIdx = stations.indexWhere((s) => s.status.isActive);
    if (activeIdx == -1 || stations[activeIdx].status != StationStatus.waiting) {
      throw const InvalidTrackerTransitionException(
        'Antrean hanya berlaku saat pos aktif berstatus menunggu.',
      );
    }

    final updated = stations[activeIdx].copyWith(
      queueAhead: queueAhead < 0 ? 0 : queueAhead,
    );
    stations[activeIdx] = updated;
    _stationsByBooking[bookingId] = stations;

    await _persistState();
    _notifyChanged();
    return updated;
  }

  @override
  Future<BookingRecord> validateDoctorDev(String bookingId) async {
    await _ensureHydrated();
    final bookingIdx = _bookings.indexWhere((b) => b.id == bookingId);
    if (bookingIdx == -1) {
      throw const InvalidTrackerTransitionException(
        'Booking tidak ditemukan.',
      );
    }
    final booking = _bookings[bookingIdx];
    if (booking.status != BookingStatus.awaitingValidation) {
      throw const InvalidTrackerTransitionException(
        'Validasi dokter hanya dapat dilakukan setelah semua pos selesai (Menunggu Dokter).',
      );
    }

    final updated = booking.copyWith(status: BookingStatus.published);
    _bookings[bookingIdx] = updated;

    await _persistState();
    _notifyChanged();
    return updated;
  }

  /// Helper untuk pengujian simulasi slot penuh mendadak.
  void forceMarkSlotFull(String slotId) {
    final idx = _slots.indexWhere((s) => s.id == slotId);
    if (idx != -1) {
      _slots[idx] = _slots[idx].copyWith(bookedCount: _slots[idx].capacity);
    }
  }

  @override
  Future<void> resetMockData() async {
    _hydrated = true;
    _simulateTrackerError = false;
    _bookings.clear();
    _stationsByBooking.clear();
    _sequence = 1;
    _seedSlots();
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_bookingsStorageKey);
      await prefs.remove(_stationsStorageKey);
    } catch (_) {
      // Abaikan bila prefs belum tersedia.
    }
    _notifyChanged();
  }
}
