import 'dart:async';
import 'dart:math';

import 'package:dio/dio.dart';

import '../../../core/network/api_client.dart';
import '../../home/models/mcu_package.dart';
import '../../tracker/models/booking_station.dart';
import '../models/booking_models.dart';
import 'booking_repository.dart';

/// Implementasi REST API untuk [BookingRepository] menuju backend MCU-Care.
///
/// Menyinkronkan slot jadwal, pembuatan/pembatalan booking, dan Live Tracker
/// secara langsung ke database Laravel & Dashboard Panel Klinik.
class ApiBookingRepository implements BookingRepository {
  ApiBookingRepository({required this.apiClient});

  static const Duration _activePollInterval = Duration(seconds: 8);
  static const Duration _trackerPollInterval = Duration(seconds: 6);

  final ApiClient apiClient;
  final Random _random = Random();

  final Map<String, StreamController<BookingRecord?>> _activeControllers = {};
  final Map<String, Timer> _activeTimers = {};

  final Map<String, StreamController<List<BookingStation>>> _trackerControllers =
      {};
  final Map<String, Timer> _trackerTimers = {};

  @override
  Future<List<ScheduleSlot>> getAvailableSlots({
    required String facilityId,
    DateTime? fromDate,
    int days = 14,
  }) async {
    try {
      final query = <String, dynamic>{'days': days.clamp(1, 31)};
      if (fromDate != null) {
        query['from_date'] = _formatDate(fromDate);
      }

      final response = await apiClient.get<Map<String, dynamic>>(
        '/schedule-slots',
        queryParameters: query,
      );
      final rawList = response.data?['data'];
      if (rawList is! List) return const [];

      return rawList
          .whereType<Map<String, dynamic>>()
          .map(_parseSlot)
          .toList();
    } on DioException catch (e) {
      throw Exception(ApiErrorData.fromDioException(e).message);
    }
  }

  @override
  Future<BookingRecord?> getActiveBooking({
    required String facilityId,
    required String patientId,
  }) async {
    final blocking = await getBlockingBooking(
      facilityId: facilityId,
      patientId: patientId,
    );
    if (blocking != null) return blocking;

    // Jika tidak ada booking berjalan, cek booking published terbaru agar hasil
    // yang belum dibuka tetap tampil pada Beranda/E-Tiket sesuai aturan UI.
    try {
      final published = await getPublishedBookings(
        facilityId: facilityId,
        patientId: patientId,
      );
      return published.isNotEmpty ? published.first : null;
    } catch (_) {
      return null;
    }
  }

  @override
  Future<BookingRecord?> getBlockingBooking({
    required String facilityId,
    required String patientId,
  }) async {
    try {
      final response =
          await apiClient.get<Map<String, dynamic>>('/bookings/active');
      final raw = response.data?['data'];
      if (raw is! Map<String, dynamic>) return null;
      return _parseBooking(raw);
    } on DioException catch (e) {
      throw Exception(ApiErrorData.fromDioException(e).message);
    }
  }

  @override
  Future<List<BookingRecord>> getPublishedBookings({
    required String facilityId,
    required String patientId,
  }) async {
    try {
      final response = await apiClient.get<Map<String, dynamic>>(
        '/bookings/published',
        queryParameters: const {'per_page': 20},
      );
      final rawList = response.data?['data'];
      if (rawList is! List) return const [];

      return rawList
          .whereType<Map<String, dynamic>>()
          .map(_parseBooking)
          .toList();
    } on DioException catch (e) {
      throw Exception(ApiErrorData.fromDioException(e).message);
    }
  }

  @override
  Stream<BookingRecord?> watchActiveBooking({
    required String facilityId,
    required String patientId,
  }) {
    final key = '$facilityId::$patientId';
    var controller = _activeControllers[key];
    if (controller == null || controller.isClosed) {
      controller = StreamController<BookingRecord?>.broadcast(
        onListen: () {
          _pollActiveBooking(key, facilityId, patientId);
          _activeTimers[key]?.cancel();
          _activeTimers[key] = Timer.periodic(
            _activePollInterval,
            (_) => _pollActiveBooking(key, facilityId, patientId),
          );
        },
        onCancel: () {
          _activeTimers.remove(key)?.cancel();
        },
      );
      _activeControllers[key] = controller;
    } else {
      // Picu pembaruan segera untuk listener baru.
      _pollActiveBooking(key, facilityId, patientId);
    }
    return controller.stream;
  }

  Future<void> _pollActiveBooking(
    String key,
    String facilityId,
    String patientId,
  ) async {
    final controller = _activeControllers[key];
    if (controller == null || controller.isClosed) return;
    if (!apiClient.hasAuthToken) return;

    try {
      final booking = await getActiveBooking(
        facilityId: facilityId,
        patientId: patientId,
      );
      if (!controller.isClosed) {
        controller.add(booking);
      }
    } catch (e) {
      if (!controller.isClosed) {
        controller.addError(e);
      }
    }
  }

  void _emitActiveToAll(BookingRecord? booking) {
    for (final controller in _activeControllers.values) {
      if (!controller.isClosed) {
        controller.add(booking);
      }
    }
  }

  @override
  Stream<List<BookingStation>> watchTracker(String bookingId) {
    var controller = _trackerControllers[bookingId];
    if (controller == null || controller.isClosed) {
      controller = StreamController<List<BookingStation>>.broadcast(
        onListen: () {
          _pollTracker(bookingId);
          _trackerTimers[bookingId]?.cancel();
          _trackerTimers[bookingId] = Timer.periodic(
            _trackerPollInterval,
            (_) => _pollTracker(bookingId),
          );
        },
        onCancel: () {
          _trackerTimers.remove(bookingId)?.cancel();
        },
      );
      _trackerControllers[bookingId] = controller;
    } else {
      _pollTracker(bookingId);
    }
    return controller.stream;
  }

  Future<void> _pollTracker(String bookingId) async {
    final controller = _trackerControllers[bookingId];
    if (controller == null || controller.isClosed) return;
    if (!apiClient.hasAuthToken) return;

    try {
      final response = await apiClient.get<Map<String, dynamic>>(
        '/bookings/${Uri.encodeComponent(bookingId)}/tracker',
      );
      final data = response.data?['data'];
      if (data is! Map<String, dynamic>) {
        if (!controller.isClosed) controller.add(const []);
        return;
      }

      final rawStations = data['stations'];
      final stations = rawStations is List
          ? rawStations
              .whereType<Map<String, dynamic>>()
              .map((s) => _parseStation(s, bookingId))
              .toList()
          : <BookingStation>[];

      stations.sort((a, b) => a.order.compareTo(b.order));
      if (!controller.isClosed) {
        controller.add(stations);
      }
    } on DioException catch (e) {
      final err = ApiErrorData.fromDioException(e);
      if (!controller.isClosed) {
        controller.addError(Exception(err.message));
      }
    } catch (e) {
      if (!controller.isClosed) {
        controller.addError(e);
      }
    }
  }

  @override
  Future<BookingRecord?> getBookingById(String bookingId) async {
    try {
      final response = await apiClient.get<Map<String, dynamic>>(
        '/bookings/${Uri.encodeComponent(bookingId)}',
      );
      final raw = response.data?['data'];
      if (raw is! Map<String, dynamic>) return null;
      return _parseBooking(raw);
    } on DioException catch (e) {
      final err = ApiErrorData.fromDioException(e);
      if (err.statusCode == 404) return null;
      throw Exception(err.message);
    }
  }

  @override
  Future<BookingRecord> createBooking({
    required String facilityId,
    required String patientId,
    required McuPackage package,
    required ScheduleSlot slot,
  }) async {
    final idempotencyKey =
        'bk-${DateTime.now().microsecondsSinceEpoch}-${_random.nextInt(999999).toString().padLeft(6, '0')}';

    try {
      final response = await apiClient.post<Map<String, dynamic>>(
        '/bookings',
        data: {
          'package_id': package.id,
          'slot_id': slot.id,
        },
        options: Options(
          headers: {'Idempotency-Key': idempotencyKey},
        ),
      );

      final raw = response.data?['data'];
      if (raw is! Map<String, dynamic>) {
        throw Exception('Respons pembuatan booking tidak valid.');
      }
      final created = _parseBooking(
        raw,
        fallbackPackage: package,
        fallbackSlot: slot,
      );
      _emitActiveToAll(created);
      return created;
    } on DioException catch (e) {
      final err = ApiErrorData.fromDioException(e);
      if (err.code == 'SLOT_FULL') {
        throw SlotFullException(err.message);
      }
      if (err.code == 'ACTIVE_BOOKING_EXISTS') {
        final existing = await getBlockingBooking(
          facilityId: facilityId,
          patientId: patientId,
        );
        if (existing != null) {
          throw ActiveBookingExistsException(existing);
        }
      }
      throw Exception(err.message);
    }
  }

  @override
  Future<BookingRecord> cancelBooking({
    required String bookingId,
    required String reason,
  }) async {
    try {
      final response = await apiClient.post<Map<String, dynamic>>(
        '/bookings/${Uri.encodeComponent(bookingId)}/cancel',
        data: {'reason': reason.trim()},
      );
      final raw = response.data?['data'];
      if (raw is! Map<String, dynamic>) {
        throw Exception('Respons pembatalan booking tidak valid.');
      }
      final cancelled = _parseBooking(raw);
      _emitActiveToAll(null);
      return cancelled;
    } on DioException catch (e) {
      final err = ApiErrorData.fromDioException(e);
      if (err.code == 'CANCELLATION_NOT_ALLOWED' ||
          err.code == 'INVALID_STATUS_TRANSITION') {
        throw BookingCancellationNotAllowedException(err.message);
      }
      if (err.code == 'CANCELLATION_TOO_LATE') {
        final cutoff =
            (err.details['cutoff_hours'] as num?)?.toInt() ?? 2;
        throw CancellationTooLateException(cutoffHours: cutoff);
      }
      throw Exception(err.message);
    }
  }

  @override
  Future<BookingRecord?> recordPaymentDev(String bookingId) {
    throw UnsupportedError(
      'Catat pembayaran melalui Dashboard Panel Klinik saat terhubung ke server.',
    );
  }

  @override
  Future<BookingRecord?> updateBookingStatusDev(
    String bookingId,
    BookingStatus status,
  ) {
    throw UnsupportedError(
      'Ubah status booking melalui Dashboard Panel Klinik saat terhubung ke server.',
    );
  }

  @override
  Future<BookingStation> startActiveStationDev(String bookingId) {
    throw UnsupportedError(
      'Kelola antrean pos melalui Dashboard Panel Klinik saat terhubung ke server.',
    );
  }

  @override
  Future<BookingRecord> completeActiveStationDev(String bookingId) {
    throw UnsupportedError(
      'Kelola antrean pos melalui Dashboard Panel Klinik saat terhubung ke server.',
    );
  }

  @override
  Future<BookingRecord> skipActiveStationDev(String bookingId) {
    throw UnsupportedError(
      'Kelola antrean pos melalui Dashboard Panel Klinik saat terhubung ke server.',
    );
  }

  @override
  Future<BookingStation> setActiveStationQueueAheadDev(
    String bookingId,
    int queueAhead,
  ) {
    throw UnsupportedError(
      'Antrean dihitung otomatis oleh server berdasarkan kunjungan aktif.',
    );
  }

  @override
  Future<BookingRecord> validateDoctorDev(String bookingId) {
    throw UnsupportedError(
      'Validasi dokter dilakukan melalui Dashboard Panel Klinik.',
    );
  }

  @override
  Future<void> resetMockData() async {
    // Tidak ada data mock yang perlu direset pada mode API nyata.
  }

  ScheduleSlot _parseSlot(Map<String, dynamic> json) {
    final slotDateStr = (json['slot_date'] as String? ?? '').trim();
    final parsedDate = DateTime.tryParse(slotDateStr) ?? DateTime.now();
    final start = (json['start_time'] as String? ?? '').trim();
    final end = (json['end_time'] as String? ?? '').trim();
    final sessionLabel = (json['session_label'] as String? ?? '').trim().isNotEmpty
        ? (json['session_label'] as String).trim()
        : '$start – $end';

    return ScheduleSlot(
      id: (json['id'] as String? ?? '').trim(),
      facilityId: (json['facility_id'] as String? ?? '').trim(),
      date: DateTime(parsedDate.year, parsedDate.month, parsedDate.day),
      sessionLabel: sessionLabel,
      capacity: (json['quota'] as num?)?.toInt() ?? 0,
      bookedCount: (json['booked_count'] as num?)?.toInt() ?? 0,
    );
  }

  BookingRecord _parseBooking(
    Map<String, dynamic> json, {
    McuPackage? fallbackPackage,
    ScheduleSlot? fallbackSlot,
  }) {
    final pkgJson = json['package'] as Map<String, dynamic>?;
    final slotJson = json['slot'] as Map<String, dynamic>?;

    final rawDate = (slotJson?['slot_date'] as String? ?? '').trim();
    final parsedSlotDate =
        DateTime.tryParse(rawDate) ?? fallbackSlot?.date ?? DateTime.now();

    final sessionLabel =
        (slotJson?['session_label'] as String? ?? '').trim().isNotEmpty
            ? (slotJson!['session_label'] as String).trim()
            : (fallbackSlot?.sessionLabel ?? '07:30 – 09:30');

    return BookingRecord(
      id: (json['id'] as String? ?? '').trim(),
      bookingCode: (json['booking_code'] as String? ?? '').trim(),
      qrToken: (json['qr_token'] as String? ?? '').trim(),
      facilityId: (json['facility_id'] as String? ?? '').trim(),
      patientId: (json['patient_id'] as String? ?? '').trim(),
      packageId: (json['package_id'] as String? ?? '').trim(),
      packageName: (pkgJson?['name'] as String? ?? fallbackPackage?.name ?? '')
          .trim(),
      slotId: (json['slot_id'] as String? ?? '').trim(),
      date: DateTime(
        parsedSlotDate.year,
        parsedSlotDate.month,
        parsedSlotDate.day,
      ),
      sessionLabel: sessionLabel,
      totalPrice: (json['total_amount'] as num?)?.round() ??
          (json['price_snapshot'] as num?)?.round() ??
          fallbackPackage?.price ??
          0,
      fastingHours: (pkgJson?['fasting_hours'] as num?)?.toInt() ??
          fallbackPackage?.fastingHours ??
          0,
      status: BookingStatus.fromName(json['status'] as String?),
      paymentStatus: PaymentStatus.fromName(json['payment_status'] as String?),
      createdAt:
          DateTime.tryParse(json['created_at'] as String? ?? '') ??
              DateTime.now(),
      cancelReason: json['cancel_reason'] as String?,
      cancelledAt: json['cancelled_at'] != null
          ? DateTime.tryParse(json['cancelled_at'] as String)
          : null,
    );
  }

  BookingStation _parseStation(Map<String, dynamic> json, String bookingId) {
    final rawQueueNo = json['queue_no'];
    final queueNoStr = rawQueueNo == null ? '-' : rawQueueNo.toString();

    return BookingStation(
      id: (json['id'] as String? ?? '').trim(),
      bookingId: bookingId,
      order: (json['sequence_no'] as num?)?.toInt() ?? 1,
      stationName: (json['station_name'] as String? ?? '').trim(),
      room: (json['room'] as String? ?? '').trim(),
      queueNo: queueNoStr,
      status: StationStatus.fromName(json['status'] as String?),
      avgMinutes: (json['avg_minutes'] as num?)?.toInt() ?? 15,
      queueAhead: (json['queue_ahead'] as num?)?.toInt() ?? 0,
      startedAt: json['started_at'] != null
          ? DateTime.tryParse(json['started_at'] as String)
          : null,
      finishedAt: json['finished_at'] != null
          ? DateTime.tryParse(json['finished_at'] as String)
          : null,
    );
  }

  String _formatDate(DateTime d) {
    return '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
  }
}
