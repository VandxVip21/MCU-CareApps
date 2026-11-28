import 'dart:typed_data';

/// Kontrak repository untuk mengambil dokumen PDF hasil Medical Check-Up.
///
/// PENTING (PRINSIP ARSITEKTUR):
/// - PDF yang dihasilkan implementasi mock adalah CONTOH BENTUK.
///   Di produksi, dokumen PDF dibuat dan ditandatangani oleh backend; aplikasi
///   hanya mengambil byte PDF (lewat tautan bertanda tangan berumur pendek)
///   dan membagikannya melalui lembar bagikan sistem.
/// - Tanda tangan pada PDF adalah gambar tanda tangan dokter ditambah QR
///   verifikasi. Ini BUKAN tanda tangan elektronik tersertifikasi.
/// - PDF diproses di memori dan tidak disimpan permanen oleh aplikasi
///   (tidak ada cache disk lintas sesi).
abstract class ResultDocumentRepository {
  /// Mengambil byte PDF hasil MCU untuk [bookingId] yang berstatus `published`.
  ///
  /// Melempar [Exception] apabila booking belum berstatus `published` atau
  /// dokumen tidak tersedia.
  Future<Uint8List> getResultPdf(String bookingId);
}
