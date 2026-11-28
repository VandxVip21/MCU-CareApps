import 'dart:typed_data';

import 'package:intl/intl.dart';

import '../../../core/config/app_config.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/status_badge.dart';
import '../../auth/models/patient_profile.dart';
import '../../clinic/models/facility.dart';
import 'result_models.dart';

/// Satu baris parameter hasil MCU untuk tabel pada dokumen PDF.
/// Model murni tanpa ketergantungan pada widget `package:pdf`.
class PdfResultRow {
  const PdfResultRow({
    required this.parameterName,
    required this.value,
    required this.unit,
    required this.reference,
    required this.flagLabel,
    required this.isAbnormal,
  });

  final String parameterName;
  final String value;
  final String unit;
  final String reference;
  final String flagLabel;
  final bool isAbnormal;
}

/// Kelompok baris hasil MCU berdasarkan kategori pemeriksaan untuk PDF.
class PdfResultCategorySection {
  const PdfResultCategorySection({
    required this.categoryLabel,
    required this.rows,
  });

  final String categoryLabel;
  final List<PdfResultRow> rows;
}

/// Elemen berurutan pada kolom kanan blok penutup (tanda tangan & QR) PDF.
enum PdfSignatureElement {
  label,
  tanggal,
  tandaTangan,
  qr,
  nama,
  sip,
}

/// Seluruh konten terstruktur dokumen PDF hasil MCU yang diturunkan murni dari
/// data domain ([ResultBundle], [PatientProfile], [Facility]).
///
/// Pemisahan model murni ini memungkinkan seluruh isi dokumen (termasuk
/// masking NIK, logo/inisial kop, tautan verifikasi, payload QR, urutan blok
/// penutup, baris abnormal, dan catatan revisi) diuji langsung tanpa perlu
/// mem-parsing byte biner PDF.
class PdfContent {
  const PdfContent({
    required this.clinicDisplayName,
    required this.clinicFullName,
    required this.clinicAddress,
    required this.clinicPhone,
    required this.clinicInitials,
    required this.logoBytes,
    required this.documentTitle,
    required this.patientName,
    required this.nikMasked,
    required this.dobAndAge,
    required this.genderLabel,
    required this.packageName,
    required this.bookingCode,
    required this.examDateFormatted,
    required this.fitnessStatusLabel,
    required this.summary,
    required this.recommendation,
    required this.isRevised,
    required this.revisedLine,
    required this.categories,
    required this.doctorSectionLabel,
    required this.doctorName,
    required this.doctorSip,
    required this.publishedDateFormatted,
    required this.doctorSignatureBytes,
    required this.signatureBlockOrder,
    required this.verifyToken,
    required this.verifyShortCode,
    required this.verifyUrl,
    required this.qrPayload,
    required this.qrInstruction,
    required this.footerNotice,
    required this.showSampleWatermark,
    required this.watermarkText,
  });

  // Kop klinik
  final String clinicDisplayName;
  final String clinicFullName;
  final String clinicAddress;
  final String clinicPhone;
  final String clinicInitials;

  /// Byte logo klinik (opsional). Jika null/kosong, kop memakai kotak inisial teal.
  final Uint8List? logoBytes;

  bool get hasClinicLogo => logoBytes != null && logoBytes!.isNotEmpty;

  // Judul dokumen
  final String documentTitle;

  // Blok identitas dua kolom
  final String patientName;
  final String nikMasked;
  final String dobAndAge;
  final String genderLabel;
  final String packageName;
  final String bookingCode;
  final String examDateFormatted;

  // Blok kesimpulan
  final String fitnessStatusLabel;
  final String summary;
  final String recommendation;
  final bool isRevised;
  final String? revisedLine;

  // Tabel hasil per kategori
  final List<PdfResultCategorySection> categories;

  // Blok penutup: validasi dokter, tanda tangan, dan QR verifikasi
  // Catatan: Tanda tangan di PDF = gambar tanda tangan dokter + QR verifikasi.
  // Ini BUKAN tanda tangan elektronik tersertifikasi.
  // Produksi: gambar tanda tangan diambil dari staff_profiles.signature_url.
  final String doctorSectionLabel;
  final String doctorName;
  final String doctorSip;
  final String publishedDateFormatted;
  final Uint8List? doctorSignatureBytes;
  final List<PdfSignatureElement> signatureBlockOrder;

  bool get hasDoctorSignature =>
      doctorSignatureBytes != null && doctorSignatureBytes!.isNotEmpty;

  final String verifyToken;
  final String verifyShortCode;
  final String verifyUrl;

  /// Payload QR verifikasi. WAJIB HANYA berisi tautan verifikasi;
  /// tidak boleh memuat NIK ataupun nama pasien.
  final String qrPayload;
  final String qrInstruction;

  // Catatan kaki (TEKS CONTOH — wajib diverifikasi oleh klinik sebelum produksi).
  final String footerNotice;

  // Watermark contoh selama mode data tiruan aktif
  final bool showSampleWatermark;
  final String watermarkText;

  static const String defaultDocumentTitle = 'HASIL MEDICAL CHECK-UP';
  static const String defaultDoctorSectionLabel = 'Dokter Penanggung Jawab';
  static const String defaultWatermarkText = 'CONTOH - BUKAN DOKUMEN RESMI';
  static const String defaultQrInstruction =
      'Pindai kode QR untuk memeriksa keaslian dokumen';

  // TEKS CONTOH — wajib diverifikasi oleh klinik sebelum produksi.
  static const String defaultFooterNotice =
      'Dokumen ini dibuat secara elektronik. Periksa keasliannya melalui kode QR.';

  /// Mengambil 2 huruf inisial dari `displayName` (kata pertama & kedua),
  /// misal `"MCU-CARE CLINIC"` -> `"MC"`.
  static String initialsFromDisplayName(String displayName) {
    final words = displayName
        .trim()
        .split(RegExp(r'\s+'))
        .where((w) => w.isNotEmpty)
        .toList();
    if (words.isEmpty) return 'MC';
    if (words.length >= 2) {
      return '${words[0][0]}${words[1][0]}'.toUpperCase();
    }
    final single = words.first;
    if (single.length >= 2) {
      return single.substring(0, 2).toUpperCase();
    }
    return single.toUpperCase();
  }

  /// Membangun [PdfContent] secara deterministik dari data hasil, pasien, dan klinik.
  factory PdfContent.fromData({
    required ResultBundle bundle,
    required PatientProfile patient,
    required Facility facility,
    Uint8List? logoBytes,
    Uint8List? doctorSignatureBytes,
    String verifyBaseUrl = AppConfig.verifyBaseUrl,
    bool showSampleWatermark = AppConfig.useMockData,
  }) {
    final normalizedBase = verifyBaseUrl.trim().replaceAll(RegExp(r'/+$'), '');
    final token = bundle.conclusion.pdfVerifyToken.trim();
    final verifyUrl = '$normalizedBase/$token';
    final shortCode = _deriveShortVerifyCode(token);

    final ageYears = _calculateAgeAt(patient.dob, bundle.examDate);
    final dobFormatted = DateFormat('d MMMM yyyy', 'id_ID').format(patient.dob);

    final revisedLine = (bundle.isRevised && bundle.revisedAt != null)
        ? 'Direvisi pada ${AppFormatters.dateFull(bundle.revisedAt!)}'
        : null;

    final categories = bundle.resultsByCategory.entries
        .map(
          (entry) => PdfResultCategorySection(
            categoryLabel: entry.key.label,
            rows: entry.value
                .map(
                  (item) => PdfResultRow(
                    parameterName: item.parameterName,
                    value: item.formattedRawValue,
                    unit: (item.unit ?? '').trim().isEmpty
                        ? '-'
                        : item.unit!.trim(),
                    reference: (item.referenceText ?? '').trim().isEmpty
                        ? '-'
                        : item.referenceText!.trim(),
                    flagLabel: item.flag.label,
                    isAbnormal: item.flag.needsAttention,
                  ),
                )
                .toList(),
          ),
        )
        .toList();

    final hasSig =
        doctorSignatureBytes != null && doctorSignatureBytes.isNotEmpty;
    final signatureOrder = <PdfSignatureElement>[
      PdfSignatureElement.label,
      PdfSignatureElement.tanggal,
      if (hasSig) PdfSignatureElement.tandaTangan,
      PdfSignatureElement.qr,
      PdfSignatureElement.nama,
      PdfSignatureElement.sip,
    ];

    return PdfContent(
      clinicDisplayName: facility.displayName,
      clinicFullName: facility.name,
      clinicAddress: facility.address,
      clinicPhone: facility.phone,
      clinicInitials: initialsFromDisplayName(facility.displayName),
      logoBytes: (logoBytes != null && logoBytes.isNotEmpty) ? logoBytes : null,
      documentTitle: defaultDocumentTitle,
      patientName: patient.name,
      nikMasked: formatNikMasked(patient.nik),
      dobAndAge: '$dobFormatted ($ageYears tahun)',
      genderLabel: patient.gender.label,
      packageName: bundle.packageName,
      bookingCode: bundle.bookingCode,
      examDateFormatted: AppFormatters.dateFull(bundle.examDate),
      fitnessStatusLabel: bundle.conclusion.fitnessStatus.label,
      summary: bundle.conclusion.summary,
      recommendation: bundle.conclusion.recommendation,
      isRevised: bundle.isRevised,
      revisedLine: revisedLine,
      categories: categories,
      doctorSectionLabel: defaultDoctorSectionLabel,
      doctorName: bundle.conclusion.doctorName,
      doctorSip: 'SIP: ${bundle.conclusion.doctorSip}',
      publishedDateFormatted:
          AppFormatters.dateFull(bundle.conclusion.publishedAt),
      doctorSignatureBytes: hasSig ? doctorSignatureBytes : null,
      signatureBlockOrder: List<PdfSignatureElement>.unmodifiable(signatureOrder),
      verifyToken: token,
      verifyShortCode: shortCode,
      verifyUrl: verifyUrl,
      // ISI QR HANYA tautan verifikasi — tanpa NIK atau nama pasien.
      qrPayload: verifyUrl,
      qrInstruction: defaultQrInstruction,
      footerNotice: defaultFooterNotice,
      showSampleWatermark: showSampleWatermark,
      watermarkText: defaultWatermarkText,
    );
  }

  static int _calculateAgeAt(DateTime dob, DateTime referenceDate) {
    var years = referenceDate.year - dob.year;
    final hasHadBirthday = (referenceDate.month > dob.month) ||
        (referenceDate.month == dob.month && referenceDate.day >= dob.day);
    if (!hasHadBirthday) years -= 1;
    return years < 0 ? 0 : years;
  }

  static String _deriveShortVerifyCode(String token) {
    final cleaned = token.replaceAll(RegExp(r'[^A-Za-z0-9]'), '').toUpperCase();
    if (cleaned.isEmpty) return '-';
    final tail = cleaned.length > 8
        ? cleaned.substring(cleaned.length - 8)
        : cleaned;
    if (tail.length == 8) {
      return '${tail.substring(0, 4)}-${tail.substring(4)}';
    }
    return tail;
  }
}
