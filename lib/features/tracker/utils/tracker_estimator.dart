import '../models/booking_station.dart';

/// Perhitungan murni perkiraan waktu tunggu & selesai seluruh pos pemeriksaan MCU.
///
/// Semua hasil bersifat PERKIRAAN dan bergantung pada waktu [now] yang disuntikkan
/// agar mudah diuji dengan waktu tetap.
class TrackerEstimator {
  const TrackerEstimator._();

  /// Perkiraan tunggu per pos = `queueAhead x avgMinutes` pos tersebut.
  static int waitMinutesForStation({
    required int queueAhead,
    required int avgMinutes,
  }) {
    if (queueAhead <= 0 || avgMinutes <= 0) return 0;
    return queueAhead * avgMinutes;
  }

  /// Sisa durasi pemeriksaan pada pos aktif:
  /// - `waiting`: penuh [BookingStation.avgMinutes]
  /// - `inProgress`: `max(0, avgMinutes - durasiBerjalan)` sejak `startedAt`
  /// - `done` / `skipped`: `0`
  static int remainingActiveDurationMinutes({
    required BookingStation station,
    required DateTime now,
  }) {
    if (station.status.isCompleted) return 0;
    if (station.status == StationStatus.waiting) return station.avgMinutes;
    final started = station.startedAt;
    if (started == null) return station.avgMinutes;
    final elapsed = now.difference(started).inMinutes;
    final clampedElapsed = elapsed < 0 ? 0 : elapsed;
    final remaining = station.avgMinutes - clampedElapsed;
    return remaining < 0 ? 0 : remaining;
  }

  /// Total perkiraan menit tersisa:
  /// `tunggu pos aktif + sisa durasi pos aktif + jumlah avgMinutes pos berikutnya`.
  static int totalRemainingMinutes({
    required List<BookingStation> stations,
    required DateTime now,
  }) {
    final activeIndex = stations.indexWhere((s) => s.status.isActive);
    if (activeIndex == -1) return 0;

    final active = stations[activeIndex];
    final waitActive = active.status == StationStatus.waiting
        ? waitMinutesForStation(
            queueAhead: active.queueAhead,
            avgMinutes: active.avgMinutes,
          )
        : 0;
    final remainingActive = remainingActiveDurationMinutes(
      station: active,
      now: now,
    );

    var upcomingMinutes = 0;
    for (var i = activeIndex + 1; i < stations.length; i++) {
      final station = stations[i];
      if (!station.status.isCompleted) {
        upcomingMinutes += station.avgMinutes;
      }
    }

    return waitActive + remainingActive + upcomingMinutes;
  }

  /// Perkiraan jam selesai = `now + totalRemainingMinutes`.
  static DateTime estimateCompletionTime({
    required List<BookingStation> stations,
    required DateTime now,
  }) {
    return now.add(
      Duration(
        minutes: totalRemainingMinutes(stations: stations, now: now),
      ),
    );
  }
}
