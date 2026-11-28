import '../models/result_models.dart';

/// Kontrak repository hasil Medical Check-Up pasien.
///
/// Prinsip keamanan:
/// - Hasil hanya tersedia apabila booking berstatus `published`.
/// - Data hasil TIDAK boleh disimpan ke penyimpanan lokal (SharedPreferences/disk).
abstract class ResultRepository {
  /// Mengembalikan paket hasil lengkap bila booking berstatus `published`,
  /// atau `null` bila belum diterbitkan / tidak ditemukan.
  Future<ResultBundle?> getPublishedResult({
    required String bookingId,
    required String patientId,
  });

  /// Mengembalikan daftar ringkasan seluruh hasil `published` terurut terbaru dulu.
  Future<List<ResultSummary>> listPublishedSummaries({
    required String facilityId,
    required String patientId,
  });

  /// Hook simulasi error untuk pengujian / debug.
  void setSimulateError(bool enabled);

  bool get isSimulatingError;
}
