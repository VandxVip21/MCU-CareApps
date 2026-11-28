import 'dart:typed_data';

import 'package:printing/printing.dart';

/// Antarmuka kecil untuk membuka lembar bagikan sistem bagi dokumen PDF
/// agar mudah diganti dengan implementasi palsu saat pengujian widget.
abstract class PdfSharer {
  Future<void> sharePdf({
    required Uint8List bytes,
    required String filename,
  });
}

/// Implementasi default [PdfSharer] menggunakan lembar bagikan sistem dari
/// paket `printing` (tanpa menyimpan salinan permanen di ruang aplikasi).
class PrintingPdfSharer implements PdfSharer {
  const PrintingPdfSharer();

  @override
  Future<void> sharePdf({
    required Uint8List bytes,
    required String filename,
  }) async {
    await Printing.sharePdf(bytes: bytes, filename: filename);
  }
}
