import 'package:flutter/services.dart';
import 'package:pdf/widgets.dart' as pw;

import '../../../core/config/app_config.dart';
import '../../../core/theme/app_colors.dart';
import '../../auth/models/patient_profile.dart';
import '../../clinic/models/facility.dart';
import '../models/pdf_content.dart';
import 'result_document_repository.dart';
import 'result_pdf_builder.dart';
import 'result_repository.dart';

/// Loader font ter-embed untuk PDF (default memuat aset lokal `NotoSans`).
typedef PdfFontLoader = Future<(pw.Font regular, pw.Font bold)> Function();

/// Implementasi mock [ResultDocumentRepository] berbasis memori.
///
/// CATATAN PENTING:
/// - PDF dari mock ini adalah CONTOH BENTUK. Di produksi, PDF dibuat dan
///   ditandatangani oleh backend; aplikasi hanya mengambil dan membagikannya.
/// - Tanda tangan di PDF = gambar tanda tangan dokter + QR verifikasi.
///   Ini BUKAN tanda tangan elektronik tersertifikasi.
/// - Tidak menyimpan file PDF secara permanen di penyimpanan lokal/disk.
class MockResultDocumentRepository implements ResultDocumentRepository {
  MockResultDocumentRepository({
    required this.resultRepository,
    required this.getActiveFacility,
    required this.getCurrentPatient,
    this.verifyBaseUrl = AppConfig.verifyBaseUrl,
    this.useMockData = AppConfig.useMockData,
    this.logoBytesOverride,
    this.doctorSignatureBytesOverride,
    PdfFontLoader? fontLoader,
  }) : _fontLoader = fontLoader ?? _loadBundledNotoSansFonts;

  final ResultRepository resultRepository;
  final Facility? Function() getActiveFacility;
  final PatientProfile? Function() getCurrentPatient;
  final String verifyBaseUrl;
  final bool useMockData;
  final Uint8List? logoBytesOverride;
  final Uint8List? doctorSignatureBytesOverride;
  final PdfFontLoader _fontLoader;

  (pw.Font, pw.Font)? _cachedFonts;

  static const String regularFontAsset = 'assets/fonts/NotoSans-Regular.ttf';
  static const String boldFontAsset = 'assets/fonts/NotoSans-Bold.ttf';

  static Future<(pw.Font, pw.Font)> _loadBundledNotoSansFonts() async {
    final regularData = await rootBundle.load(regularFontAsset);
    final boldData = await rootBundle.load(boldFontAsset);
    return (pw.Font.ttf(regularData), pw.Font.ttf(boldData));
  }

  /// Menyusun [PdfContent] murni untuk [bookingId] yang berstatus `published`.
  /// Mengembalikan `null` bila booking belum `published`.
  Future<PdfContent?> buildPdfContent(String bookingId) async {
    final patient = getCurrentPatient() ?? _fallbackPatient;
    final facility = getActiveFacility() ?? _fallbackFacility;

    final bundle = await resultRepository.getPublishedResult(
      bookingId: bookingId,
      patientId: patient.id,
    );
    if (bundle == null) return null;

    // Produksi: logo diunduh dari facilities.logo_url (PNG/JPG) dan di-embed; gagal unduh -> placeholder inisial.
    // Pada mode mock, tidak ada unduhan jaringan sehingga memakai placeholder inisial.
    final Uint8List? resolvedLogoBytes = logoBytesOverride;

    // Produksi: gambar tanda tangan dokter diambil dari staff_profiles.signature_url.
    // Pada mode mock tidak memiliki gambar sehingga bagian gambar tanda tangan dilewati.
    final Uint8List? resolvedSignatureBytes = doctorSignatureBytesOverride;

    return PdfContent.fromData(
      bundle: bundle,
      patient: patient,
      facility: facility,
      logoBytes: resolvedLogoBytes,
      doctorSignatureBytes: resolvedSignatureBytes,
      verifyBaseUrl: verifyBaseUrl,
      showSampleWatermark: useMockData,
    );
  }

  @override
  Future<Uint8List> getResultPdf(String bookingId) async {
    final content = await buildPdfContent(bookingId);
    if (content == null) {
      throw Exception('Dokumen PDF hanya tersedia setelah hasil diterbitkan.');
    }

    final (regularFont, boldFont) = _cachedFonts ??= await _fontLoader();
    final builder = ResultPdfBuilder(
      regularFont: regularFont,
      boldFont: boldFont,
    );
    return builder.build(content);
  }

  static final PatientProfile _fallbackPatient = PatientProfile(
    id: 'pat-contoh-001',
    name: 'Budi Pratama',
    nik: '3279011508920004',
    dob: DateTime(1992, 8, 15),
    gender: Gender.M,
    phone: '081234567890',
  );

  static const Facility _fallbackFacility = Facility(
    id: 'fac-sentra-01',
    code: 'SENTRA',
    name: 'RS Sentra Medika Nusantara',
    displayName: 'MCU-CARE CLINIC',
    logoUrl: null,
    primaryColor: AppColors.primary,
    phone: '+62 21-5550-1234',
    address: 'Jl. Kesehatan Raya No. 88, Jakarta Selatan',
    timezone: 'Asia/Jakarta',
    joinCode: 'SENTRA01',
    isActive: true,
  );
}
