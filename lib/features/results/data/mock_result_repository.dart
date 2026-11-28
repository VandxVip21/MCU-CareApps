import '../../booking/data/booking_repository.dart';
import '../../booking/models/booking_models.dart';
import '../models/result_models.dart';
import 'result_repository.dart';

/// Implementasi mock [ResultRepository] berbasis memori (TIDAK menyimpan hasil ke disk/SharedPreferences).
// =============================================================================
// DATA CONTOH, BUKAN DATA MEDIS.
// Flag dan kesimpulan medis berasal dari server/dokter; aplikasi hanya menampilkan.
// =============================================================================
class MockResultRepository implements ResultRepository {
  MockResultRepository({
    this.bookingRepository,
    this.simulatedDelay = const Duration(milliseconds: 220),
  });

  final BookingRepository? bookingRepository;
  final Duration simulatedDelay;
  bool _simulateError = false;

  // DATA CONTOH, BUKAN DATA MEDIS — riwayat 2 booking published:
  // 1) Terbaru: 15 parameter di 4 kategori, campuran normal/low/high/1 critical,
  //    hasil teks (HBsAg Negatif), kesimpulan fit_with_note, isRevised = true.
  // 2) Lebih lama: seluruh parameter normal & kesimpulan fit.
  static final List<ResultBundle> _seededBundles = [
    ResultBundle(
      bookingId: 'bkg-hist-2026-01',
      bookingCode: 'MCU-261015-008',
      packageName: 'MCU Executive Gold',
      examDate: DateTime(2026, 10, 15),
      isRevised: true,
      revisedAt: DateTime(2026, 10, 17, 14, 20),
      conclusion: MedicalConclusion(
        fitnessStatus: FitnessStatus.fitWithNote,
        summary:
            'Kondisi umum layak kerja dengan catatan peningkatan profil lipid '
            '(kolesterol LDL dan trigliserida) serta gula darah puasa sedikit di atas rujukan.',
        recommendation:
            'Disarankan konsultasi lanjutan dengan dokter penyakit dalam untuk '
            'evaluasi metabolik serta penyesuaian pola makan dan aktivitas fisik.',
        doctorName: 'dr. Ratna Wijaya, Sp.PD',
        doctorSip: '446/0812/DINKES/2023',
        pdfVerifyToken: 'vrf-261015-008-a9c4e2f1',
        publishedAt: DateTime(2026, 10, 16, 10, 30),
      ),
      results: const [
        // Kategori 1: Laboratorium (10 parameter)
        McuResult(
          id: 'r-2026-01',
          parameterName: 'Hemoglobin',
          category: ResultCategory.laboratorium,
          unit: 'g/dL',
          valueNumeric: 12.4,
          flag: ResultFlag.low,
          referenceText: '13.5 - 17.5',
        ),
        McuResult(
          id: 'r-2026-02',
          parameterName: 'Leukosit',
          category: ResultCategory.laboratorium,
          unit: 'ribu/µL',
          valueNumeric: 7.2,
          flag: ResultFlag.normal,
          referenceText: '4.0 - 10.0',
        ),
        McuResult(
          id: 'r-2026-03',
          parameterName: 'Trombosit',
          category: ResultCategory.laboratorium,
          unit: 'ribu/µL',
          valueNumeric: 268,
          flag: ResultFlag.normal,
          referenceText: '150 - 450',
        ),
        McuResult(
          id: 'r-2026-04',
          parameterName: 'Gula Darah Puasa',
          category: ResultCategory.laboratorium,
          unit: 'mg/dL',
          valueNumeric: 118,
          flag: ResultFlag.high,
          referenceText: '70 - 100',
        ),
        McuResult(
          id: 'r-2026-05',
          parameterName: 'HbA1c',
          category: ResultCategory.laboratorium,
          unit: '%',
          valueNumeric: 5.5,
          flag: ResultFlag.normal,
          referenceText: '< 5.7',
        ),
        McuResult(
          id: 'r-2026-06',
          parameterName: 'Kolesterol LDL',
          category: ResultCategory.laboratorium,
          unit: 'mg/dL',
          valueNumeric: 162,
          flag: ResultFlag.high,
          referenceText: '< 130',
        ),
        McuResult(
          id: 'r-2026-07',
          parameterName: 'Trigliserida',
          category: ResultCategory.laboratorium,
          unit: 'mg/dL',
          valueNumeric: 540,
          flag: ResultFlag.critical,
          referenceText: '< 150',
        ),
        McuResult(
          id: 'r-2026-08',
          parameterName: 'SGOT (AST)',
          category: ResultCategory.laboratorium,
          unit: 'U/L',
          valueNumeric: 24,
          flag: ResultFlag.normal,
          referenceText: '< 40',
        ),
        McuResult(
          id: 'r-2026-09',
          parameterName: 'Kreatinin',
          category: ResultCategory.laboratorium,
          unit: 'mg/dL',
          valueNumeric: 0.9,
          flag: ResultFlag.normal,
          referenceText: '0.7 - 1.3',
        ),
        McuResult(
          id: 'r-2026-10',
          parameterName: 'HBsAg',
          category: ResultCategory.laboratorium,
          valueText: 'Negatif',
          flag: ResultFlag.normal,
          referenceText: 'Negatif',
        ),

        // Kategori 2: Radiologi (1 parameter)
        McuResult(
          id: 'r-2026-11',
          parameterName: 'Rontgen Thorax PA',
          category: ResultCategory.radiologi,
          valueText: 'Cor dan pulmo dalam batas normal',
          flag: ResultFlag.normal,
          referenceText: 'Normal',
        ),

        // Kategori 3: EKG (1 parameter)
        McuResult(
          id: 'r-2026-12',
          parameterName: 'Rekam Jantung (EKG 12 Lead)',
          category: ResultCategory.ekg,
          valueText: 'Sinus rhythm normal',
          flag: ResultFlag.normal,
          referenceText: 'Sinus rhythm normal',
        ),

        // Kategori 4: Pemeriksaan Fisik (3 parameter)
        McuResult(
          id: 'r-2026-13',
          parameterName: 'Tekanan Darah',
          category: ResultCategory.pemeriksaanFisik,
          unit: 'mmHg',
          valueText: '122/78',
          flag: ResultFlag.normal,
          referenceText: '< 130/85',
        ),
        McuResult(
          id: 'r-2026-14',
          parameterName: 'Indeks Massa Tubuh (IMT)',
          category: ResultCategory.pemeriksaanFisik,
          unit: 'kg/m²',
          valueNumeric: 23.4,
          flag: ResultFlag.normal,
          referenceText: '18.5 - 24.9',
        ),
        McuResult(
          id: 'r-2026-15',
          parameterName: 'Tajam Penglihatan (Visus)',
          category: ResultCategory.pemeriksaanFisik,
          valueText: 'OD 6/6, OS 6/6',
          flag: ResultFlag.normal,
          referenceText: '6/6',
        ),
      ],
    ),
    ResultBundle(
      bookingId: 'bkg-hist-2025-01',
      bookingCode: 'MCU-251010-003',
      packageName: 'MCU Basic Sehat',
      examDate: DateTime(2025, 10, 10),
      isRevised: false,
      conclusion: MedicalConclusion(
        fitnessStatus: FitnessStatus.fit,
        summary:
            'Seluruh parameter pemeriksaan berada dalam rentang rujukan normal.',
        recommendation:
            'Pertahankan pola hidup sehat, cukup istirahat, dan lakukan pemeriksaan rutin tahunan.',
        doctorName: 'dr. Hendra Kusuma',
        doctorSip: '446/0419/DINKES/2022',
        pdfVerifyToken: 'vrf-251010-003-7b2d9e40',
        publishedAt: DateTime(2025, 10, 11, 9, 15),
      ),
      results: const [
        McuResult(
          id: 'r-2025-01',
          parameterName: 'Hemoglobin',
          category: ResultCategory.laboratorium,
          unit: 'g/dL',
          valueNumeric: 14.8,
          flag: ResultFlag.normal,
          referenceText: '13.5 - 17.5',
        ),
        McuResult(
          id: 'r-2025-02',
          parameterName: 'Gula Darah Puasa',
          category: ResultCategory.laboratorium,
          unit: 'mg/dL',
          valueNumeric: 88,
          flag: ResultFlag.normal,
          referenceText: '70 - 100',
        ),
        McuResult(
          id: 'r-2025-03',
          parameterName: 'Kolesterol Total',
          category: ResultCategory.laboratorium,
          unit: 'mg/dL',
          valueNumeric: 176,
          flag: ResultFlag.normal,
          referenceText: '< 200',
        ),
        McuResult(
          id: 'r-2025-04',
          parameterName: 'Asam Urat',
          category: ResultCategory.laboratorium,
          unit: 'mg/dL',
          valueNumeric: 5.4,
          flag: ResultFlag.normal,
          referenceText: '3.4 - 7.0',
        ),
        McuResult(
          id: 'r-2025-05',
          parameterName: 'Tekanan Darah',
          category: ResultCategory.pemeriksaanFisik,
          unit: 'mmHg',
          valueText: '118/76',
          flag: ResultFlag.normal,
          referenceText: '< 130/85',
        ),
      ],
    ),
  ];

  @override
  bool get isSimulatingError => _simulateError;

  @override
  void setSimulateError(bool enabled) {
    _simulateError = enabled;
  }

  Future<void> _delay() async {
    if (simulatedDelay > Duration.zero) {
      await Future<void>.delayed(simulatedDelay);
    }
  }

  /// Membangun paket hasil di memori untuk booking sesi yang baru divalidasi (`published`).
  ResultBundle _buildDynamicPublishedBundle(BookingRecord booking) {
    return ResultBundle(
      bookingId: booking.id,
      bookingCode: booking.bookingCode,
      packageName: booking.packageName,
      examDate: booking.date,
      isRevised: false,
      conclusion: MedicalConclusion(
        fitnessStatus: FitnessStatus.fitWithNote,
        summary:
            'Pemeriksaan selesai dengan sebagian besar parameter normal serta '
            'sedikit peningkatan gula darah puasa.',
        recommendation:
            'Jaga pola makan seimbang, olahraga teratur, dan jadwalkan kontrol ulang bila diperlukan.',
        doctorName: 'dr. Ratna Wijaya, Sp.PD',
        doctorSip: '446/0812/DINKES/2023',
        pdfVerifyToken:
            'vrf-${booking.bookingCode.toLowerCase().replaceAll(RegExp(r'[^a-z0-9-]'), '')}-91c4',
        publishedAt: booking.date,
      ),
      results: [
        McuResult(
          id: '${booking.id}-1',
          parameterName: 'Hemoglobin',
          category: ResultCategory.laboratorium,
          unit: 'g/dL',
          valueNumeric: 14.2,
          flag: ResultFlag.normal,
          referenceText: '13.5 - 17.5',
        ),
        McuResult(
          id: '${booking.id}-2',
          parameterName: 'Gula Darah Puasa',
          category: ResultCategory.laboratorium,
          unit: 'mg/dL',
          valueNumeric: 112,
          flag: ResultFlag.high,
          referenceText: '70 - 100',
        ),
        McuResult(
          id: '${booking.id}-3',
          parameterName: 'Kolesterol Total',
          category: ResultCategory.laboratorium,
          unit: 'mg/dL',
          valueNumeric: 185,
          flag: ResultFlag.normal,
          referenceText: '< 200',
        ),
        McuResult(
          id: '${booking.id}-4',
          parameterName: 'HBsAg',
          category: ResultCategory.laboratorium,
          valueText: 'Negatif',
          flag: ResultFlag.normal,
          referenceText: 'Negatif',
        ),
        McuResult(
          id: '${booking.id}-5',
          parameterName: 'Rontgen Thorax PA',
          category: ResultCategory.radiologi,
          valueText: 'Cor dan pulmo dalam batas normal',
          flag: ResultFlag.normal,
          referenceText: 'Normal',
        ),
        McuResult(
          id: '${booking.id}-6',
          parameterName: 'Rekam Jantung (EKG 12 Lead)',
          category: ResultCategory.ekg,
          valueText: 'Sinus rhythm normal',
          flag: ResultFlag.normal,
          referenceText: 'Sinus rhythm normal',
        ),
        McuResult(
          id: '${booking.id}-7',
          parameterName: 'Tekanan Darah',
          category: ResultCategory.pemeriksaanFisik,
          unit: 'mmHg',
          valueText: '120/80',
          flag: ResultFlag.normal,
          referenceText: '< 130/85',
        ),
      ],
    );
  }

  @override
  Future<ResultBundle?> getPublishedResult({
    required String bookingId,
    required String patientId,
  }) async {
    await _delay();
    if (_simulateError) {
      throw Exception('Gagal memuat detail hasil MCU. Coba lagi.');
    }

    // 1. Cek riwayat statis yang memang sudah published.
    for (final bundle in _seededBundles) {
      if (bundle.bookingId == bookingId) {
        return bundle;
      }
    }

    // 2. Cek booking sesi di BookingRepository: WAJIB berstatus published.
    if (bookingRepository != null) {
      final booking = await bookingRepository!.getBookingById(bookingId);
      if (booking == null || booking.status != BookingStatus.published) {
        return null;
      }
      return _buildDynamicPublishedBundle(booking);
    }

    return null;
  }

  @override
  Future<List<ResultSummary>> listPublishedSummaries({
    required String facilityId,
    required String patientId,
  }) async {
    await _delay();
    if (_simulateError) {
      throw Exception('Gagal memuat daftar hasil MCU. Periksa koneksi Anda.');
    }

    final bundles = <ResultBundle>[..._seededBundles];

    if (bookingRepository != null) {
      final dynamicPublished = await bookingRepository!.getPublishedBookings(
        facilityId: facilityId,
        patientId: patientId,
      );
      for (final booking in dynamicPublished) {
        final exists = bundles.any((b) => b.bookingId == booking.id);
        if (!exists) {
          bundles.add(_buildDynamicPublishedBundle(booking));
        }
      }
    }

    bundles.sort((a, b) => b.examDate.compareTo(a.examDate));

    return bundles
        .map(
          (b) => ResultSummary(
            bookingId: b.bookingId,
            bookingCode: b.bookingCode,
            packageName: b.packageName,
            examDate: b.examDate,
            fitnessStatus: b.conclusion.fitnessStatus,
            abnormalCount: b.abnormalCount,
            isRevised: b.isRevised,
          ),
        )
        .toList();
  }
}
