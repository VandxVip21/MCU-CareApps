import '../utils/fasting_calculator.dart';

/// Status booking Medical Check-Up sesuai ERD.
///
/// Label dan tone UI dipusatkan di `StatusBadge` (`BookingStatusBadgeInfo`).
enum BookingStatus {
  booked,
  checkedIn,
  inProgress,
  awaitingValidation,
  published,
  cancelled,
  noShow;

  /// Booking dianggap aktif selama belum dibatalkan (`cancelled`) atau tidak hadir (`noShow`).
  bool get isActive =>
      this != BookingStatus.cancelled && this != BookingStatus.noShow;

  /// Booking yang MEMBLOKIR pemesanan baru (`maxActiveBookings`):
  /// HANYA `booked`, `checkedIn`, `inProgress`, `awaitingValidation`.
  /// Booking `published` TIDAK memblokir pemesanan baru.
  bool get blocksNewBooking =>
      this == BookingStatus.booked ||
      this == BookingStatus.checkedIn ||
      this == BookingStatus.inProgress ||
      this == BookingStatus.awaitingValidation;

  /// Aturan ERD: pembatalan pada lapisan bisnis hanya diperbolehkan dari `booked` atau `checkedIn`.
  bool get canCancelAtRepository =>
      this == BookingStatus.booked || this == BookingStatus.checkedIn;

  /// Tombol pembatalan pada UI E-Tiket hanya tampil saat status `booked`.
  bool get canShowCancelButton => this == BookingStatus.booked;

  static BookingStatus fromName(String? value) {
    final normalized = (value ?? '').trim();
    switch (normalized) {
      case 'checked_in':
        return BookingStatus.checkedIn;
      case 'in_progress':
        return BookingStatus.inProgress;
      case 'awaiting_validation':
        return BookingStatus.awaitingValidation;
      case 'no_show':
        return BookingStatus.noShow;
    }
    for (final s in values) {
      if (s.name == normalized) return s;
    }
    return BookingStatus.booked;
  }
}

/// Status pembayaran di klinik (loket).
enum PaymentStatus {
  pending,
  paid;

  static PaymentStatus fromName(String? value) {
    return value == PaymentStatus.paid.name
        ? PaymentStatus.paid
        : PaymentStatus.pending;
  }
}

/// Slot jadwal kedatangan MCU per tanggal dan sesi.
class ScheduleSlot {
  const ScheduleSlot({
    required this.id,
    required this.facilityId,
    required this.date,
    required this.sessionLabel,
    required this.capacity,
    required this.bookedCount,
  });

  final String id;
  final String facilityId;
  final DateTime date;
  final String sessionLabel;
  final int capacity;
  final int bookedCount;

  int get remainingQuota => (capacity - bookedCount).clamp(0, capacity);
  bool get isFull => remainingQuota <= 0;
  bool get isLowQuota => remainingQuota > 0 && remainingQuota <= 3;

  String get availabilityLabel {
    if (isFull) return 'Penuh';
    if (isLowQuota) return 'Sisa $remainingQuota';
    return 'Tersedia';
  }

  ScheduleSlot copyWith({int? bookedCount}) {
    return ScheduleSlot(
      id: id,
      facilityId: facilityId,
      date: date,
      sessionLabel: sessionLabel,
      capacity: capacity,
      bookedCount: bookedCount ?? this.bookedCount,
    );
  }
}

/// Data booking MCU pasien.
class BookingRecord {
  const BookingRecord({
    required this.id,
    required this.bookingCode,
    required this.qrToken,
    required this.facilityId,
    required this.patientId,
    required this.packageId,
    required this.packageName,
    required this.slotId,
    required this.date,
    required this.sessionLabel,
    required this.totalPrice,
    required this.fastingHours,
    required this.status,
    required this.paymentStatus,
    required this.createdAt,
    this.cancelReason,
    this.cancelledAt,
  });

  final String id;
  final String bookingCode;

  /// Token opak khusus pemindaian loket. TIDAK boleh memuat NIK, nama, atau data pribadi.
  final String qrToken;
  final String facilityId;
  final String patientId;
  final String packageId;
  final String packageName;
  final String slotId;
  final DateTime date;
  final String sessionLabel;
  final int totalPrice;
  final int fastingHours;
  final BookingStatus status;
  final PaymentStatus paymentStatus;
  final DateTime createdAt;
  final String? cancelReason;
  final DateTime? cancelledAt;

  /// Waktu mulai sesi kedatangan sebagai [DateTime].
  DateTime get sessionStartDateTime => FastingCalculator.sessionStartDateTime(
        date: date,
        sessionLabel: sessionLabel,
      );

  /// Waktu paling lambat mulai puasa (`null` jika [fastingHours] == 0).
  DateTime? get fastingStartDateTime => FastingCalculator.computeFastingStart(
        date: date,
        sessionLabel: sessionLabel,
        fastingHours: fastingHours,
      );

  BookingRecord copyWith({
    BookingStatus? status,
    PaymentStatus? paymentStatus,
    String? cancelReason,
    DateTime? cancelledAt,
  }) {
    return BookingRecord(
      id: id,
      bookingCode: bookingCode,
      qrToken: qrToken,
      facilityId: facilityId,
      patientId: patientId,
      packageId: packageId,
      packageName: packageName,
      slotId: slotId,
      date: date,
      sessionLabel: sessionLabel,
      totalPrice: totalPrice,
      fastingHours: fastingHours,
      status: status ?? this.status,
      paymentStatus: paymentStatus ?? this.paymentStatus,
      createdAt: createdAt,
      cancelReason: cancelReason ?? this.cancelReason,
      cancelledAt: cancelledAt ?? this.cancelledAt,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'bookingCode': bookingCode,
      'qrToken': qrToken,
      'facilityId': facilityId,
      'patientId': patientId,
      'packageId': packageId,
      'packageName': packageName,
      'slotId': slotId,
      'date': date.toIso8601String(),
      'sessionLabel': sessionLabel,
      'totalPrice': totalPrice,
      'fastingHours': fastingHours,
      'status': status.name,
      'paymentStatus': paymentStatus.name,
      'createdAt': createdAt.toIso8601String(),
      'cancelReason': cancelReason,
      'cancelledAt': cancelledAt?.toIso8601String(),
    };
  }

  factory BookingRecord.fromJson(Map<String, dynamic> json) {
    return BookingRecord(
      id: json['id'] as String? ?? '',
      bookingCode: json['bookingCode'] as String? ?? '',
      qrToken: json['qrToken'] as String? ?? '',
      facilityId: json['facilityId'] as String? ?? '',
      patientId: json['patientId'] as String? ?? '',
      packageId: json['packageId'] as String? ?? '',
      packageName: json['packageName'] as String? ?? '',
      slotId: json['slotId'] as String? ?? '',
      date: DateTime.tryParse(json['date'] as String? ?? '') ?? DateTime.now(),
      sessionLabel: json['sessionLabel'] as String? ?? '',
      totalPrice: (json['totalPrice'] as num?)?.toInt() ?? 0,
      fastingHours: (json['fastingHours'] as num?)?.toInt() ?? 12,
      status: BookingStatus.fromName(json['status'] as String?),
      paymentStatus: PaymentStatus.fromName(json['paymentStatus'] as String?),
      createdAt:
          DateTime.tryParse(json['createdAt'] as String? ?? '') ?? DateTime.now(),
      cancelReason: json['cancelReason'] as String?,
      cancelledAt: json['cancelledAt'] != null
          ? DateTime.tryParse(json['cancelledAt'] as String)
          : null,
    );
  }
}

/// Exception saat pasien masih memiliki booking aktif pada klinik yang sama.
class ActiveBookingExistsException implements Exception {
  const ActiveBookingExistsException(this.activeBooking);

  final BookingRecord activeBooking;

  @override
  String toString() => 'Anda masih memiliki booking aktif.';
}

/// Exception saat kuota sesi baru saja habis saat konfirmasi booking.
class SlotFullException implements Exception {
  const SlotFullException([
    this.message = 'Sesi baru saja penuh, pilih sesi lain',
  ]);

  final String message;

  @override
  String toString() => message;
}

/// Exception saat pembatalan ditolak karena status booking sudah tidak memungkinkan dibatalkan.
class BookingCancellationNotAllowedException implements Exception {
  const BookingCancellationNotAllowedException([
    this.message =
        'Booking tidak dapat dibatalkan karena pemeriksaan sudah berjalan atau selesai.',
  ]);

  final String message;

  @override
  String toString() => message;
}

/// Exception saat pembatalan ditolak karena terlalu dekat dengan jadwal sesi (`cancelCutoffHours`).
class CancellationTooLateException implements Exception {
  const CancellationTooLateException({
    required this.cutoffHours,
  });

  final int cutoffHours;

  @override
  String toString() =>
      'Pembatalan tidak dapat dilakukan kurang dari $cutoffHours jam sebelum jadwal sesi.';
}
