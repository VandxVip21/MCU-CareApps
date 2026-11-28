import '../../booking/models/booking_models.dart';
import '../utils/tracker_estimator.dart';

/// Status tiap pos pemeriksaan MCU pada Live Tracker.
enum StationStatus {
  waiting,
  inProgress,
  done,
  skipped;

  bool get isCompleted =>
      this == StationStatus.done || this == StationStatus.skipped;

  bool get isActive =>
      this == StationStatus.waiting || this == StationStatus.inProgress;

  static StationStatus fromName(String? value) {
    final normalized = (value ?? '').trim();
    if (normalized == 'in_progress') {
      return StationStatus.inProgress;
    }
    for (final s in values) {
      if (s.name == normalized) return s;
    }
    return StationStatus.waiting;
  }
}

/// Model satu pos pemeriksaan pada perjalanan MCU pasien.
class BookingStation {
  const BookingStation({
    required this.id,
    required this.bookingId,
    required this.order,
    required this.stationName,
    required this.room,
    required this.queueNo,
    required this.status,
    required this.avgMinutes,
    required this.queueAhead,
    this.startedAt,
    this.finishedAt,
  });

  final String id;
  final String bookingId;
  final int order;
  final String stationName;
  final String room;
  final String queueNo;
  final StationStatus status;
  final int avgMinutes;

  /// Jumlah pasien di antrean sebelum pasien saat ini pada pos ini.
  final int queueAhead;
  final DateTime? startedAt;
  final DateTime? finishedAt;

  /// Perkiraan waktu tunggu pos ini = queueAhead x avgMinutes.
  int get estimatedWaitMinutes => TrackerEstimator.waitMinutesForStation(
        queueAhead: queueAhead,
        avgMinutes: avgMinutes,
      );

  BookingStation copyWith({
    StationStatus? status,
    int? queueAhead,
    DateTime? startedAt,
    DateTime? finishedAt,
    bool clearStartedAt = false,
    bool clearFinishedAt = false,
  }) {
    return BookingStation(
      id: id,
      bookingId: bookingId,
      order: order,
      stationName: stationName,
      room: room,
      queueNo: queueNo,
      status: status ?? this.status,
      avgMinutes: avgMinutes,
      queueAhead: queueAhead ?? this.queueAhead,
      startedAt: clearStartedAt ? null : (startedAt ?? this.startedAt),
      finishedAt: clearFinishedAt ? null : (finishedAt ?? this.finishedAt),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'bookingId': bookingId,
      'order': order,
      'stationName': stationName,
      'room': room,
      'queueNo': queueNo,
      'status': status.name,
      'avgMinutes': avgMinutes,
      'queueAhead': queueAhead,
      'startedAt': startedAt?.toIso8601String(),
      'finishedAt': finishedAt?.toIso8601String(),
    };
  }

  factory BookingStation.fromJson(Map<String, dynamic> json) {
    return BookingStation(
      id: json['id'] as String? ?? '',
      bookingId: json['bookingId'] as String? ?? '',
      order: (json['order'] as num?)?.toInt() ?? 1,
      stationName: json['stationName'] as String? ?? '',
      room: json['room'] as String? ?? '',
      queueNo: json['queueNo'] as String? ?? '',
      status: StationStatus.fromName(json['status'] as String?),
      avgMinutes: (json['avgMinutes'] as num?)?.toInt() ?? 15,
      queueAhead: (json['queueAhead'] as num?)?.toInt() ?? 0,
      startedAt: json['startedAt'] != null
          ? DateTime.tryParse(json['startedAt'] as String)
          : null,
      finishedAt: json['finishedAt'] != null
          ? DateTime.tryParse(json['finishedAt'] as String)
          : null,
    );
  }
}

/// Ringkasan terstruktur progres tracker dari daftar pos berurutan.
class TrackerSnapshot {
  const TrackerSnapshot({
    required this.booking,
    required this.stations,
  });

  final BookingRecord booking;
  final List<BookingStation> stations;

  int get totalCount => stations.length;

  int get doneCount =>
      stations.where((s) => s.status == StationStatus.done).length;

  int get skippedCount =>
      stations.where((s) => s.status == StationStatus.skipped).length;

  int get completedCount =>
      stations.where((s) => s.status.isCompleted).length;

  bool get allProcessed => totalCount > 0 && completedCount == totalCount;

  double get progress => totalCount == 0 ? 0 : completedCount / totalCount;

  int get activeStationIndex => stations.indexWhere((s) => s.status.isActive);

  BookingStation? get activeStation =>
      activeStationIndex == -1 ? null : stations[activeStationIndex];

  BookingStation? get nextStation {
    final idx = activeStationIndex;
    if (idx == -1) return null;
    for (var i = idx + 1; i < stations.length; i++) {
      if (!stations[i].status.isCompleted) {
        return stations[i];
      }
    }
    return null;
  }

  /// Nomor pos aktif untuk tampilan "Pos {x} dari {n}".
  int get currentStepNumber {
    final active = activeStation;
    if (active != null) return active.order;
    return totalCount;
  }
}

/// Exception saat perpindahan status tracker melanggar urutan ketat.
class InvalidTrackerTransitionException implements Exception {
  const InvalidTrackerTransitionException(this.message);

  final String message;

  @override
  String toString() => message;
}
