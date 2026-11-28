import '../models/mcu_package.dart';
import 'package_repository.dart';

/// Implementasi mock [PackageRepository] berisi katalog paket MCU realistis.
class MockPackageRepository implements PackageRepository {
  MockPackageRepository({
    this.simulatedDelay = const Duration(milliseconds: 220),
  });

  final Duration simulatedDelay;
  bool _simulateError = false;

  // ===========================================================================
  // TEKS CONTOH. Isi persiapan nyata ditentukan dan diverifikasi oleh
  // klinik/dokter. BELUM ADA DI ERD: perlu tabel package_preparations saat
  // backend.
  // ===========================================================================
  static const List<PreparationItem> _defaultPreparations = [
    PreparationItem(
      id: 'prep-ktp',
      text: 'Bawa KTP asli untuk verifikasi identitas di loket',
      sortOrder: 1,
    ),
    PreparationItem(
      id: 'prep-early',
      text: 'Datang 15 menit lebih awal sebelum sesi dimulai',
      sortOrder: 2,
    ),
    PreparationItem(
      id: 'prep-meds',
      text: 'Bawa daftar obat yang rutin dikonsumsi',
      sortOrder: 3,
    ),
    PreparationItem(
      id: 'prep-alcohol',
      text: 'Hindari konsumsi alkohol 24 jam sebelumnya',
      sortOrder: 4,
    ),
    PreparationItem(
      id: 'prep-clothes',
      text: 'Pakai pakaian yang nyaman dan mudah digulung lengannya',
      sortOrder: 5,
    ),
  ];

  // DATA CONTOH
  static const List<McuPackage> _seedPackages = [
    McuPackage(
      id: 'pkg-exec-gold',
      facilityId: 'fac-sentra-01',
      name: 'MCU Executive Gold',
      category: PackageCategory.executive,
      subtitle: 'Pemeriksaan Lengkap & Jantung',
      description:
          'Paket pemeriksaan kesehatan menyeluruh untuk mendeteksi dini risiko '
          'metabolik, kardiovaskular, fungsi hati & ginjal, radiologi thorax, '
          'serta evaluasi kebugaran kerja bersama dokter MCU.',
      price: 1450000,
      originalPrice: 1800000,
      durationLabel: '± 3 jam',
      fastingLabel: '10–12 Jam',
      fastingHours: 12,
      isPopular: true,
      stations: [
        PackageStationGroup(
          order: 1,
          stationName: 'Pendaftaran & Tanda Vital',
          items: [
            'Verifikasi E-Tiket QR & Anamnesis',
            'Tekanan Darah, Nadi & Saturasi Oksigen',
            'Tinggi Badan, Berat Badan & Indeks Massa Tubuh (IMT)',
          ],
        ),
        PackageStationGroup(
          order: 2,
          stationName: 'Laboratorium Darah & Urine',
          items: [
            'Hematologi Lengkap (Darah Rutin)',
            'Profil Lipid (Kolesterol Total, LDL, HDL, Trigliserida)',
            'Gula Darah Puasa & HbA1c',
            'Fungsi Hati (SGOT, SGPT) & Fungsi Ginjal (Ureum, Kreatinin, Asam Urat)',
            'Urine Lengkap',
          ],
        ),
        PackageStationGroup(
          order: 3,
          stationName: 'Radiologi & Jantung',
          items: [
            'Rontgen Thorax PA Digital',
            'Rekam Jantung (EKG 12 Lead)',
          ],
        ),
        PackageStationGroup(
          order: 4,
          stationName: 'Pemeriksaan Fisik & Review Dokter',
          items: [
            'Pemeriksaan Fisik Menyeluruh oleh Dokter MCU',
            'Kesimpulan Fit to Work & Rekomendasi Medis',
          ],
        ),
      ],
    ),
    McuPackage(
      id: 'pkg-basic-sehat',
      facilityId: 'fac-sentra-01',
      name: 'MCU Basic Sehat',
      category: PackageCategory.basic,
      subtitle: 'Skrining Rutin Tahunan',
      description:
          'Pemeriksaan dasar yang ideal untuk pemantauan kesehatan rutin '
          'tahunan meliputi darah rutin, kolesterol, gula darah puasa, dan '
          'konsultasi dokter umum.',
      price: 450000,
      originalPrice: 550000,
      durationLabel: '± 1,5 jam',
      fastingLabel: '10–12 Jam',
      fastingHours: 12,
      isPopular: true,
      stations: [
        PackageStationGroup(
          order: 1,
          stationName: 'Pendaftaran & Tanda Vital',
          items: [
            'Verifikasi E-Tiket QR',
            'Tekanan Darah & Pengukuran IMT',
          ],
        ),
        PackageStationGroup(
          order: 2,
          stationName: 'Laboratorium Dasar',
          items: [
            'Hematologi Lengkap',
            'Gula Darah Puasa',
            'Kolesterol Total & Asam Urat',
          ],
        ),
        PackageStationGroup(
          order: 3,
          stationName: 'Review Dokter',
          items: [
            'Pemeriksaan Fisik Umum',
            'Laporan Hasil & Saran Kesehatan',
          ],
        ),
      ],
    ),
    McuPackage(
      id: 'pkg-pranikah',
      facilityId: 'fac-sentra-01',
      name: 'MCU Pra-Nikah',
      category: PackageCategory.praNikah,
      subtitle: 'Skrining Kesehatan Calon Pasangan',
      description:
          'Skrining prakonsepsi lengkap untuk mendeteksi penyakit menular, '
          'golongan darah & rhesus, serta kesiapan kesehatan reproduksi '
          'sebelum menikah.',
      price: 1150000,
      originalPrice: 1350000,
      durationLabel: '± 2 jam',
      fastingLabel: '8–10 Jam',
      fastingHours: 10,
      isPopular: true,
      stations: [
        PackageStationGroup(
          order: 1,
          stationName: 'Pendaftaran & Tanda Vital',
          items: [
            'Verifikasi Identitas & Tanda Vital',
            'Pengukuran Antropometri',
          ],
        ),
        PackageStationGroup(
          order: 2,
          stationName: 'Laboratorium Pra-Nikah',
          items: [
            'Hematologi Lengkap & Golongan Darah (ABO + Rhesus)',
            'Skrining HBsAg, Anti-HIV & VDRL',
            'Gula Darah Puasa & Urine Lengkap',
          ],
        ),
        PackageStationGroup(
          order: 3,
          stationName: 'Radiologi & Konsultasi Dokter',
          items: [
            'Rontgen Thorax PA',
            'Konsultasi Kesehatan Pra-Nikah',
          ],
        ),
      ],
    ),
    McuPackage(
      id: 'pkg-korporat-fit',
      facilityId: 'fac-sentra-01',
      name: 'MCU Korporat Fit-to-Work',
      category: PackageCategory.korporat,
      subtitle: 'Standar K3 & Evaluasi Kerja',
      description:
          'Paket khusus karyawan dan rekrutmen perusahaan sesuai standar K3 '
          'dengan sertifikat kelayakan kerja (Fit to Work) resmi rumah sakit.',
      price: 780000,
      originalPrice: 950000,
      durationLabel: '± 2 jam',
      fastingLabel: '10–12 Jam',
      fastingHours: 12,
      isPopular: false,
      stations: [
        PackageStationGroup(
          order: 1,
          stationName: 'Pendaftaran & Visus Mata',
          items: [
            'Tanda Vital & IMT',
            'Tes Ketajaman Penglihatan & Buta Warna (Ishihara)',
          ],
        ),
        PackageStationGroup(
          order: 2,
          stationName: 'Laboratorium & Radiologi',
          items: [
            'Hematologi, Gula Darah Puasa & Fungsi Hati',
            'Urine Lengkap',
            'Rontgen Thorax PA',
          ],
        ),
        PackageStationGroup(
          order: 3,
          stationName: 'Review Dokter Okupasi',
          items: [
            'Pemeriksaan Fisik K3',
            'Penerbitan Sertifikat Fit to Work',
          ],
        ),
      ],
    ),
    McuPackage(
      id: 'pkg-basic-silver',
      facilityId: 'fac-sentra-01',
      name: 'MCU Silver Lengkap',
      category: PackageCategory.basic,
      subtitle: 'Darah Lengkap, Ginjal & Hati',
      description:
          'Pilihan seimbang untuk memeriksa kesehatan metabolik, fungsi hati, '
          'fungsi ginjal, dan rontgen paru dengan durasi singkat.',
      price: 750000,
      originalPrice: 920000,
      durationLabel: '± 2 jam',
      fastingLabel: '10–12 Jam',
      fastingHours: 12,
      isPopular: true,
      stations: [
        PackageStationGroup(
          order: 1,
          stationName: 'Pendaftaran & Tanda Vital',
          items: ['Verifikasi E-Tiket QR', 'Tekanan Darah & IMT'],
        ),
        PackageStationGroup(
          order: 2,
          stationName: 'Laboratorium Lengkap',
          items: [
            'Hematologi & Urine Lengkap',
            'Profil Lipid & Gula Darah Puasa',
            'SGOT, SGPT, Ureum, Kreatinin, Asam Urat',
          ],
        ),
        PackageStationGroup(
          order: 3,
          stationName: 'Radiologi & Review Dokter',
          items: ['Rontgen Thorax PA', 'Konsultasi Dokter MCU'],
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

  @override
  Future<List<McuPackage>> getPackages({required String facilityId}) async {
    await _delay();
    if (_simulateError) {
      throw Exception('Gagal memuat daftar paket MCU. Periksa koneksi Anda.');
    }
    return _seedPackages
        .where((p) => p.facilityId == facilityId || facilityId.isEmpty)
        .toList();
  }

  @override
  Future<McuPackage?> getPackageById({
    required String facilityId,
    required String packageId,
  }) async {
    await _delay();
    if (_simulateError) {
      throw Exception('Gagal memuat detail paket MCU.');
    }
    for (final pkg in _seedPackages) {
      if (pkg.id == packageId) return pkg;
    }
    return null;
  }

  @override
  Future<List<PreparationItem>> getPreparation(String packageId) async {
    await _delay();
    if (_simulateError) {
      throw Exception('Gagal memuat daftar persiapan MCU.');
    }
    final sorted = List<PreparationItem>.from(_defaultPreparations)
      ..sort((a, b) => a.sortOrder.compareTo(b.sortOrder));
    return List<PreparationItem>.unmodifiable(sorted);
  }
}
