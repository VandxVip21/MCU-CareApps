import 'dart:math' as math;
import 'dart:typed_data';

import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../models/pdf_content.dart';

/// Penyusun dokumen PDF hasil MCU ukuran A4 berbahasa Indonesia.
///
/// - Menggunakan font ter-embed dari aset ([NotoSans-Regular] & [NotoSans-Bold])
///   tanpa unduhan jaringan dan tanpa font monospace.
/// - Dirancang agar tetap jelas terbaca pada cetakan hitam-putih
///   (baris abnormal dicetak tebal disertai teks flag eksplisit).
/// - Watermark diagonal `"CONTOH - BUKAN DOKUMEN RESMI"` ditampilkan pada
///   setiap halaman bila [PdfContent.showSampleWatermark] bernilai `true`.
class ResultPdfBuilder {
  const ResultPdfBuilder({
    required this.regularFont,
    required this.boldFont,
  });

  final pw.Font regularFont;
  final pw.Font boldFont;

  static const PdfColor _tealPrimary = PdfColor.fromInt(0xFF0F766E);
  static const PdfColor _inkPrimary = PdfColor.fromInt(0xFF111827);
  static const PdfColor _inkSecondary = PdfColor.fromInt(0xFF4B5563);
  static const PdfColor _borderColor = PdfColor.fromInt(0xFFCBD5E1);
  static const PdfColor _borderStrong = PdfColor.fromInt(0xFF64748B);
  static const PdfColor _headerFill = PdfColor.fromInt(0xFFE2E8F0);
  static const PdfColor _softFill = PdfColor.fromInt(0xFFF8FAFC);
  static const PdfColor _abnormalRowFill = PdfColor.fromInt(0xFFF1F5F9);
  static const PdfColor _watermarkColor = PdfColor.fromInt(0xFFE2E8F0);

  Future<Uint8List> build(PdfContent content) async {
    final doc = pw.Document(
      title: '${content.documentTitle} - ${content.bookingCode}',
      author: content.clinicFullName,
      creator: content.clinicDisplayName,
    );

    final theme = pw.ThemeData.withFont(
      base: regularFont,
      bold: boldFont,
    );

    final pageTheme = pw.PageTheme(
      pageFormat: PdfPageFormat.a4,
      margin: const pw.EdgeInsets.fromLTRB(36, 36, 36, 40),
      theme: theme,
      buildBackground: (context) {
        if (!content.showSampleWatermark) {
          return pw.SizedBox();
        }
        return pw.FullPage(
          ignoreMargins: true,
          child: pw.Center(
            child: pw.Transform.rotate(
              angle: math.pi / 5.5,
              child: pw.Text(
                content.watermarkText,
                textAlign: pw.TextAlign.center,
                style: pw.TextStyle(
                  font: boldFont,
                  fontSize: 28,
                  color: _watermarkColor,
                  letterSpacing: 1.2,
                ),
              ),
            ),
          ),
        );
      },
    );

    doc.addPage(
      pw.MultiPage(
        pageTheme: pageTheme,
        footer: (context) => _buildFooter(content, context),
        build: (context) => [
          _buildClinicHeader(content),
          pw.SizedBox(height: 12),
          _buildDocumentTitle(content),
          pw.SizedBox(height: 12),
          _buildIdentityBlock(content),
          pw.SizedBox(height: 14),
          _buildConclusionBlock(content),
          pw.SizedBox(height: 16),
          ..._buildCategoryTables(content),
          pw.SizedBox(height: 16),
          _buildClosingSignatureAndQrBlock(content),
        ],
      ),
    );

    return doc.save();
  }

  pw.Widget _buildClinicHeader(PdfContent content) {
    final logoSize = 18 * PdfPageFormat.mm; // sekitar 18 mm (~51 pt)

    return pw.Container(
      width: double.infinity,
      padding: const pw.EdgeInsets.only(bottom: 10),
      decoration: const pw.BoxDecoration(
        border: pw.Border(
          bottom: pw.BorderSide(color: _inkPrimary, width: 1.4),
        ),
      ),
      child: pw.Row(
        crossAxisAlignment: pw.CrossAxisAlignment.center,
        children: [
          _buildClinicLogoWidget(content, logoSize),
          pw.SizedBox(width: 12),
          pw.Expanded(
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              mainAxisSize: pw.MainAxisSize.min,
              children: [
                pw.Text(
                  content.clinicDisplayName,
                  style: pw.TextStyle(
                    font: boldFont,
                    fontSize: 14,
                    color: _inkPrimary,
                  ),
                ),
                pw.SizedBox(height: 2),
                pw.Text(
                  content.clinicFullName,
                  style: pw.TextStyle(
                    font: boldFont,
                    fontSize: 10,
                    color: _inkPrimary,
                  ),
                ),
                pw.SizedBox(height: 2),
                pw.Text(
                  '${content.clinicAddress}  •  Telp: ${content.clinicPhone}',
                  style: pw.TextStyle(
                    font: regularFont,
                    fontSize: 8.5,
                    color: _inkSecondary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  pw.Widget _buildClinicLogoWidget(PdfContent content, double size) {
    final bytes = content.logoBytes;
    if (bytes != null && bytes.isNotEmpty) {
      try {
        final image = pw.MemoryImage(bytes);
        return pw.Container(
          width: size,
          height: size,
          alignment: pw.Alignment.center,
          child: pw.Image(
            image,
            width: size,
            height: size,
            fit: pw.BoxFit.contain,
          ),
        );
      } catch (_) {
        // Gagal memuat / mendekode gambar logo -> jatuh ke placeholder inisial.
      }
    }

    return pw.Container(
      width: size,
      height: size,
      alignment: pw.Alignment.center,
      decoration: const pw.BoxDecoration(
        color: _tealPrimary,
        borderRadius: pw.BorderRadius.all(pw.Radius.circular(8)),
      ),
      child: pw.Text(
        content.clinicInitials,
        style: pw.TextStyle(
          font: boldFont,
          fontSize: 18,
          color: PdfColors.white,
          letterSpacing: 0.8,
        ),
      ),
    );
  }

  pw.Widget _buildDocumentTitle(PdfContent content) {
    return pw.Center(
      child: pw.Text(
        content.documentTitle,
        style: pw.TextStyle(
          font: boldFont,
          fontSize: 13.5,
          letterSpacing: 0.6,
          color: _inkPrimary,
        ),
      ),
    );
  }

  pw.Widget _buildIdentityBlock(PdfContent content) {
    return pw.Container(
      padding: const pw.EdgeInsets.all(10),
      decoration: pw.BoxDecoration(
        color: _softFill,
        border: pw.Border.all(color: _borderColor, width: 0.8),
        borderRadius: const pw.BorderRadius.all(pw.Radius.circular(4)),
      ),
      child: pw.Row(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Expanded(
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                _buildIdentityRow('Nama', content.patientName),
                pw.SizedBox(height: 4),
                _buildIdentityRow('NIK', content.nikMasked),
                pw.SizedBox(height: 4),
                _buildIdentityRow('Tgl. Lahir / Usia', content.dobAndAge),
                pw.SizedBox(height: 4),
                _buildIdentityRow('Jenis Kelamin', content.genderLabel),
              ],
            ),
          ),
          pw.SizedBox(width: 14),
          pw.Expanded(
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                _buildIdentityRow('Paket', content.packageName),
                pw.SizedBox(height: 4),
                _buildIdentityRow('Kode Booking', content.bookingCode),
                pw.SizedBox(height: 4),
                _buildIdentityRow('Tgl. Pemeriksaan', content.examDateFormatted),
              ],
            ),
          ),
        ],
      ),
    );
  }

  pw.Widget _buildIdentityRow(String label, String value) {
    return pw.Row(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.SizedBox(
          width: 78,
          child: pw.Text(
            label,
            style: pw.TextStyle(
              font: regularFont,
              fontSize: 8.5,
              color: _inkSecondary,
            ),
          ),
        ),
        pw.Text(
          ': ',
          style: pw.TextStyle(
            font: regularFont,
            fontSize: 8.5,
            color: _inkSecondary,
          ),
        ),
        pw.Expanded(
          child: pw.Text(
            value,
            style: pw.TextStyle(
              font: boldFont,
              fontSize: 8.5,
              color: _inkPrimary,
            ),
          ),
        ),
      ],
    );
  }

  pw.Widget _buildConclusionBlock(PdfContent content) {
    return pw.Container(
      width: double.infinity,
      padding: const pw.EdgeInsets.all(10),
      decoration: pw.BoxDecoration(
        border: pw.Border.all(color: _borderStrong, width: 1),
        borderRadius: const pw.BorderRadius.all(pw.Radius.circular(4)),
      ),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            crossAxisAlignment: pw.CrossAxisAlignment.center,
            children: [
              pw.Text(
                'KESIMPULAN',
                style: pw.TextStyle(
                  font: boldFont,
                  fontSize: 9.5,
                  letterSpacing: 0.4,
                  color: _inkPrimary,
                ),
              ),
              pw.Container(
                padding:
                    const pw.EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: pw.BoxDecoration(
                  color: _headerFill,
                  border: pw.Border.all(color: _borderStrong, width: 0.8),
                  borderRadius:
                      const pw.BorderRadius.all(pw.Radius.circular(3)),
                ),
                child: pw.Text(
                  content.fitnessStatusLabel,
                  style: pw.TextStyle(
                    font: boldFont,
                    fontSize: 9,
                    color: _inkPrimary,
                  ),
                ),
              ),
            ],
          ),
          if (content.revisedLine != null) ...[
            pw.SizedBox(height: 6),
            pw.Container(
              width: double.infinity,
              padding:
                  const pw.EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: pw.BoxDecoration(
                color: _softFill,
                border: pw.Border.all(color: _borderColor, width: 0.7),
                borderRadius: const pw.BorderRadius.all(pw.Radius.circular(3)),
              ),
              child: pw.Text(
                content.revisedLine!,
                style: pw.TextStyle(
                  font: boldFont,
                  fontSize: 8.5,
                  color: _inkPrimary,
                ),
              ),
            ),
          ],
          pw.SizedBox(height: 8),
          pw.Text(
            'Ringkasan',
            style: pw.TextStyle(
              font: boldFont,
              fontSize: 8.5,
              color: _inkSecondary,
            ),
          ),
          pw.SizedBox(height: 2),
          pw.Text(
            content.summary,
            style: pw.TextStyle(
              font: regularFont,
              fontSize: 9,
              color: _inkPrimary,
              lineSpacing: 2,
            ),
          ),
          pw.SizedBox(height: 7),
          pw.Text(
            'Rekomendasi',
            style: pw.TextStyle(
              font: boldFont,
              fontSize: 8.5,
              color: _inkSecondary,
            ),
          ),
          pw.SizedBox(height: 2),
          pw.Text(
            content.recommendation,
            style: pw.TextStyle(
              font: regularFont,
              fontSize: 9,
              color: _inkPrimary,
              lineSpacing: 2,
            ),
          ),
        ],
      ),
    );
  }

  List<pw.Widget> _buildCategoryTables(PdfContent content) {
    final widgets = <pw.Widget>[];

    for (var i = 0; i < content.categories.length; i++) {
      final section = content.categories[i];
      if (i > 0) {
        widgets.add(pw.SizedBox(height: 12));
      }

      final heading = pw.Padding(
        padding: const pw.EdgeInsets.only(bottom: 5),
        child: pw.Text(
          section.categoryLabel.toUpperCase(),
          style: pw.TextStyle(
            font: boldFont,
            fontSize: 9.5,
            letterSpacing: 0.3,
            color: _inkPrimary,
          ),
        ),
      );

      final table = pw.Table(
        border: pw.TableBorder.all(color: _borderColor, width: 0.6),
        columnWidths: const {
          0: pw.FlexColumnWidth(3.1),
          1: pw.FlexColumnWidth(2.1),
          2: pw.FlexColumnWidth(1.2),
          3: pw.FlexColumnWidth(1.9),
          4: pw.FlexColumnWidth(1.4),
        },
        children: [
          pw.TableRow(
            repeat: true,
            decoration: const pw.BoxDecoration(color: _headerFill),
            children: [
              _tableHeaderCell('Parameter'),
              _tableHeaderCell('Hasil'),
              _tableHeaderCell('Satuan'),
              _tableHeaderCell('Rujukan'),
              _tableHeaderCell('Keterangan'),
            ],
          ),
          ...section.rows.map(
            (row) => pw.TableRow(
              decoration: row.isAbnormal
                  ? const pw.BoxDecoration(color: _abnormalRowFill)
                  : null,
              children: [
                _tableDataCell(row.parameterName, isBold: row.isAbnormal),
                _tableDataCell(row.value, isBold: row.isAbnormal),
                _tableDataCell(row.unit, isBold: row.isAbnormal),
                _tableDataCell(row.reference, isBold: false),
                _tableDataCell(row.flagLabel, isBold: row.isAbnormal),
              ],
            ),
          ),
        ],
      );

      // Kategori singkat dijaga utuh dengan judulnya agar judul tidak tertinggal
      // sendirian di bawah halaman; kategori panjang tetap langsung di MultiPage
      // agar tabel bisa mengalir ke halaman berikut tanpa memotong baris.
      if (section.rows.length <= 5) {
        widgets.add(
          pw.Row(
            children: [
              pw.Expanded(
                child: pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  mainAxisSize: pw.MainAxisSize.min,
                  children: [heading, table],
                ),
              ),
            ],
          ),
        );
      } else {
        widgets.add(heading);
        widgets.add(table);
      }
    }

    return widgets;
  }

  pw.Widget _tableHeaderCell(String text) {
    return pw.Padding(
      padding: const pw.EdgeInsets.symmetric(horizontal: 6, vertical: 5),
      child: pw.Text(
        text,
        style: pw.TextStyle(
          font: boldFont,
          fontSize: 8.5,
          color: _inkPrimary,
        ),
      ),
    );
  }

  pw.Widget _tableDataCell(String text, {required bool isBold}) {
    return pw.Padding(
      padding: const pw.EdgeInsets.symmetric(horizontal: 6, vertical: 4.5),
      child: pw.Text(
        text,
        style: pw.TextStyle(
          font: isBold ? boldFont : regularFont,
          fontSize: 8.5,
          color: _inkPrimary,
        ),
      ),
    );
  }

  pw.Widget _buildClosingSignatureAndQrBlock(PdfContent content) {
    // Blok penutup dibungkus satu Container agar bersifat atomik (bila tidak muat
    // di sisa halaman, seluruh blok otomatis pindah ke halaman berikutnya).
    // Tanda tangan di PDF = gambar tanda tangan dokter + QR verifikasi.
    // Ini BUKAN tanda tangan elektronik tersertifikasi.
    final qrSize = 29 * PdfPageFormat.mm; // sekitar 28-30 mm (~82 pt)
    final signatureMaxHeight = 15 * PdfPageFormat.mm; // maks 15 mm

    pw.Widget? signatureImageWidget;
    final sigBytes = content.doctorSignatureBytes;
    if (sigBytes != null && sigBytes.isNotEmpty) {
      try {
        final sigImage = pw.MemoryImage(sigBytes);
        signatureImageWidget = pw.ConstrainedBox(
          constraints: pw.BoxConstraints(
            maxHeight: signatureMaxHeight,
            maxWidth: 140,
          ),
          child: pw.Image(sigImage, fit: pw.BoxFit.contain),
        );
      } catch (_) {
        signatureImageWidget = null;
      }
    }

    final rightColumnChildren = <pw.Widget>[];
    for (final element in content.signatureBlockOrder) {
      switch (element) {
        case PdfSignatureElement.label:
          rightColumnChildren.add(
            pw.Text(
              content.doctorSectionLabel,
              textAlign: pw.TextAlign.center,
              style: pw.TextStyle(
                font: regularFont,
                fontSize: 8.5,
                color: _inkSecondary,
              ),
            ),
          );
          rightColumnChildren.add(pw.SizedBox(height: 2));
        case PdfSignatureElement.tanggal:
          rightColumnChildren.add(
            pw.Text(
              'Tanggal terbit: ${content.publishedDateFormatted}',
              textAlign: pw.TextAlign.center,
              style: pw.TextStyle(
                font: regularFont,
                fontSize: 8,
                color: _inkSecondary,
              ),
            ),
          );
          rightColumnChildren.add(pw.SizedBox(height: 8));
        case PdfSignatureElement.tandaTangan:
          if (signatureImageWidget != null) {
            // Produksi: gambar tanda tangan diambil dari staff_profiles.signature_url.
            rightColumnChildren.add(signatureImageWidget);
            rightColumnChildren.add(pw.SizedBox(height: 6));
          }
        case PdfSignatureElement.qr:
          rightColumnChildren.add(
            pw.Container(
              padding: const pw.EdgeInsets.all(4),
              decoration: pw.BoxDecoration(
                color: PdfColors.white,
                border: pw.Border.all(color: _borderColor, width: 0.8),
                borderRadius: const pw.BorderRadius.all(pw.Radius.circular(3)),
              ),
              child: pw.BarcodeWidget(
                barcode: pw.Barcode.qrCode(),
                // ISI QR HANYA tautan verifikasi (tanpa NIK atau nama).
                data: content.qrPayload,
                width: qrSize,
                height: qrSize,
                drawText: false,
              ),
            ),
          );
          rightColumnChildren.add(pw.SizedBox(height: 6));
        case PdfSignatureElement.nama:
          rightColumnChildren.add(
            pw.Text(
              content.doctorName,
              textAlign: pw.TextAlign.center,
              style: pw.TextStyle(
                font: boldFont,
                fontSize: 9,
                color: _inkPrimary,
              ),
            ),
          );
          rightColumnChildren.add(pw.SizedBox(height: 2));
        case PdfSignatureElement.sip:
          rightColumnChildren.add(
            pw.Text(
              content.doctorSip,
              textAlign: pw.TextAlign.center,
              style: pw.TextStyle(
                font: regularFont,
                fontSize: 8,
                color: _inkSecondary,
              ),
            ),
          );
      }
    }

    return pw.Container(
      width: double.infinity,
      padding: const pw.EdgeInsets.all(12),
      decoration: pw.BoxDecoration(
        border: pw.Border.all(color: _borderColor, width: 0.8),
        borderRadius: const pw.BorderRadius.all(pw.Radius.circular(4)),
      ),
      child: pw.Row(
        crossAxisAlignment: pw.CrossAxisAlignment.center,
        children: [
          // Kiri: teks verifikasi, tautan verifikasi (utuh tanpa terpotong di token),
          // dan kode verifikasi pendek
          pw.Expanded(
            flex: 11,
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              mainAxisSize: pw.MainAxisSize.min,
              children: [
                pw.Text(
                  content.qrInstruction,
                  style: pw.TextStyle(
                    font: boldFont,
                    fontSize: 8.5,
                    color: _inkPrimary,
                  ),
                ),
                pw.SizedBox(height: 4),
                _buildVerifyUrlWidget(content.verifyUrl),
                pw.SizedBox(height: 6),
                pw.Text(
                  'Kode verifikasi: ${content.verifyShortCode}',
                  style: pw.TextStyle(
                    font: boldFont,
                    fontSize: 8,
                    color: _inkPrimary,
                  ),
                ),
              ],
            ),
          ),
          pw.SizedBox(width: 18),
          // Kanan: rata kanan seperti surat resmi, isi kolom ditengah & ditumpuk vertikal
          pw.Expanded(
            flex: 9,
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.center,
              mainAxisSize: pw.MainAxisSize.min,
              children: rightColumnChildren,
            ),
          ),
        ],
      ),
    );
  }

  /// Menampilkan tautan verifikasi sebagai satu teks yang TIDAK pernah
  /// terpotong di tengah token. Jika terlalu panjang untuk satu baris, font
  /// diperkecil atau baris diizinkan pecah hanya tepat setelah tanda `"/"`.
  pw.Widget _buildVerifyUrlWidget(String url) {
    final trimmed = url.trim();
    if (trimmed.length <= 52) {
      return pw.Text(
        trimmed,
        softWrap: false,
        style: pw.TextStyle(
          font: regularFont,
          fontSize: 7,
          color: _inkSecondary,
        ),
      );
    }

    final lastSlash = trimmed.lastIndexOf('/');
    if (lastSlash > 8 && lastSlash < trimmed.length - 1) {
      final prefixWithSlash = trimmed.substring(0, lastSlash + 1);
      final tokenPart = trimmed.substring(lastSlash + 1);
      return pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        mainAxisSize: pw.MainAxisSize.min,
        children: [
          pw.FittedBox(
            fit: pw.BoxFit.scaleDown,
            alignment: pw.Alignment.centerLeft,
            child: pw.Text(
              prefixWithSlash,
              softWrap: false,
              style: pw.TextStyle(
                font: regularFont,
                fontSize: 7,
                color: _inkSecondary,
              ),
            ),
          ),
          pw.FittedBox(
            fit: pw.BoxFit.scaleDown,
            alignment: pw.Alignment.centerLeft,
            child: pw.Text(
              tokenPart,
              softWrap: false,
              style: pw.TextStyle(
                font: regularFont,
                fontSize: 7,
                color: _inkSecondary,
              ),
            ),
          ),
        ],
      );
    }

    return pw.FittedBox(
      fit: pw.BoxFit.scaleDown,
      alignment: pw.Alignment.centerLeft,
      child: pw.Text(
        trimmed,
        softWrap: false,
        style: pw.TextStyle(
          font: regularFont,
          fontSize: 7,
          color: _inkSecondary,
        ),
      ),
    );
  }

  pw.Widget _buildFooter(PdfContent content, pw.Context context) {
    return pw.Container(
      margin: const pw.EdgeInsets.only(top: 8),
      padding: const pw.EdgeInsets.only(top: 6),
      decoration: const pw.BoxDecoration(
        border: pw.Border(
          top: pw.BorderSide(color: _borderColor, width: 0.7),
        ),
      ),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            children: [
              pw.Text(
                'Kode Booking: ${content.bookingCode}',
                style: pw.TextStyle(
                  font: boldFont,
                  fontSize: 7.5,
                  color: _inkSecondary,
                ),
              ),
              pw.Text(
                'Halaman ${context.pageNumber} dari ${context.pagesCount}',
                style: pw.TextStyle(
                  font: boldFont,
                  fontSize: 7.5,
                  color: _inkSecondary,
                ),
              ),
            ],
          ),
          pw.SizedBox(height: 2),
          // TEKS CONTOH — wajib diverifikasi oleh klinik sebelum produksi.
          pw.Text(
            content.footerNotice,
            style: pw.TextStyle(
              font: regularFont,
              fontSize: 7.5,
              color: _inkSecondary,
            ),
          ),
        ],
      ),
    );
  }
}
