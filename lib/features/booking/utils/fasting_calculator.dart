/// Utilitas perhitungan waktu mulai puasa berdasarkan tanggal, jam sesi, dan durasi puasa.
class FastingCalculator {
  const FastingCalculator._();

  /// Mem-parse jam mulai dari label sesi (misal `'08:30 – 09:30'` -> `(hour: 8, minute: 30)`).
  static ({int hour, int minute}) parseSessionStart(String sessionLabel) {
    final match = RegExp(r'(\d{1,2}):(\d{2})').firstMatch(sessionLabel);
    if (match == null) {
      return (hour: 8, minute: 0);
    }
    final hour = int.tryParse(match.group(1) ?? '') ?? 8;
    final minute = int.tryParse(match.group(2) ?? '') ?? 0;
    return (
      hour: hour.clamp(0, 23),
      minute: minute.clamp(0, 59),
    );
  }

  /// Menggabungkan tanggal booking dengan jam mulai sesi.
  static DateTime sessionStartDateTime({
    required DateTime date,
    required String sessionLabel,
  }) {
    final start = parseSessionStart(sessionLabel);
    return DateTime(date.year, date.month, date.day, start.hour, start.minute);
  }

  /// Menghitung batas waktu mulai puasa = waktu mulai sesi dikurangi [fastingHours].
  /// Mengembalikan `null` apabila [fastingHours] <= 0 (tidak perlu puasa).
  static DateTime? computeFastingStart({
    required DateTime date,
    required String sessionLabel,
    required int fastingHours,
  }) {
    if (fastingHours <= 0) return null;
    final start = sessionStartDateTime(date: date, sessionLabel: sessionLabel);
    return start.subtract(Duration(hours: fastingHours));
  }
}
