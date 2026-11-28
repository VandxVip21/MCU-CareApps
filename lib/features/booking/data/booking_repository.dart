import '../../home/models/mcu_package.dart';
import '../../tracker/models/booking_station.dart';
import '../models/booking_models.dart';

/// Kontrak repository jadwal slot, booking MCU, dan Live Tracker pos pemeriksaan.
abstract class BookingRepository {
  Future<List<ScheduleSlot>> getAvailableSlots({
    required String facilityId,
    DateTime? fromDate,
    int days = 14,
  });

  Future<BookingRecord?> getActiveBooking({
    required String facilityId,
    required String patientId,
  });

  /// Mengembalikan booking yang MEMBLOKIR pemesanan baru (`booked`, `checkedIn`,
  /// `inProgress`, `awaitingValidation`). Booking `published` TIDAK memblokir.
  Future<BookingRecord?> getBlockingBooking({
    required String facilityId,
    required String patientId,
  });

  /// Mengembalikan seluruh booking berstatus `published` milik pasien di klinik.
  Future<List<BookingRecord>> getPublishedBookings({
    required String facilityId,
    required String patientId,
  });

  /// Stream real-time booking aktif pasien pada klinik tertentu.
  /// Langsung memancarkan status terkini saat mulai didengarkan maupun saat berubah.
  Stream<BookingRecord?> watchActiveBooking({
    required String facilityId,
    required String patientId,
  });

  /// Stream real-time daftar pos pemeriksaan pada [bookingId].
  /// Saat backend: diganti polling berkala atau SSE/WebSocket di balik repository;
  /// layar tidak berubah.
  Stream<List<BookingStation>> watchTracker(String bookingId);

  Future<BookingRecord?> getBookingById(String bookingId);

  Future<BookingRecord> createBooking({
    required String facilityId,
    required String patientId,
    required McuPackage package,
    required ScheduleSlot slot,
  });

  /// Membatalkan booking (hanya dari status `booked` atau `checkedIn`),
  /// mengembalikan kuota slot, serta menyimpan [reason] & waktu pembatalan.
  Future<BookingRecord> cancelBooking({
    required String bookingId,
    required String reason,
  });

  /// Fungsi tiruan khusus dev: mencatat pembayaran oleh loket (`pending` -> `paid`).
  Future<BookingRecord?> recordPaymentDev(String bookingId);

  /// Fungsi tiruan khusus dev: mengubah status booking (mis. `booked` -> `checkedIn`).
  Future<BookingRecord?> updateBookingStatusDev(
    String bookingId,
    BookingStatus status,
  );

  /// Khusus dev: mulai pos aktif (`waiting` -> `inProgress`).
  Future<BookingStation> startActiveStationDev(String bookingId);

  /// Khusus dev: selesaikan pos aktif (`inProgress` -> `done`, pos berikut `waiting`
  /// atau booking menjadi `awaitingValidation` bila seluruh pos selesai).
  Future<BookingRecord> completeActiveStationDev(String bookingId);

  /// Khusus dev: lewati pos aktif (`waiting`/`inProgress` -> `skipped`).
  Future<BookingRecord> skipActiveStationDev(String bookingId);

  /// Khusus dev: atur jumlah antrean di depan pos aktif (`0`, `2`, `5`, dst.).
  Future<BookingStation> setActiveStationQueueAheadDev(
    String bookingId,
    int queueAhead,
  );

  /// Khusus dev: validasi dokter (`awaitingValidation` -> `published`).
  Future<BookingRecord> validateDoctorDev(String bookingId);

  /// Mengatur ulang data tiruan (khusus dev tools & pengujian).
  Future<void> resetMockData();
}
