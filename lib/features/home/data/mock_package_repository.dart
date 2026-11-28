import '../models/mcu_package.dart';
import 'package_repository.dart';

/// Implementasi mock [PackageRepository] berisi katalog paket MCU rumah sakit
/// yang relevan dan sering digunakan di Indonesia.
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
  static const List<PreparationItem> _basePreparations = [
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
      text: 'Bawa daftar obat rutin atau riwayat pemeriksaan sebelumnya',
      sortOrder: 3,
    ),
    PreparationItem(
      id: 'prep-alcohol',
      text: 'Hindari konsumsi alkohol dan olahraga berat 24 jam sebelumnya',
      sortOrder: 4,
    ),
    PreparationItem(
      id: 'prep-clothes',
      text: 'Gunakan pakaian dua potong yang nyaman dan mudah digulung lengannya',
      sortOrder: 5,
    ),
  ];

  // DATA CONTOH — 20 paket MCU standar rumah sakit di 8 kategori
  static const List<McuPackage> _seedPackages = [
    // -------------------------------------------------------------------------
    // 1. EXECUTIVE (Komprehensif Menyeluruh)
    // -------------------------------------------------------------------------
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
    // -------------------------------------------------------------------------
    // 2. BASIC (Skrining Rutin & Dasar)
    // -------------------------------------------------------------------------
    McuPackage(
      id: 'pkg-basic-sehat',
      facilityId: 'fac-sentra-01',
      name: 'MCU Basic Sehat',
      category: PackageCategory.basic,
      subtitle: 'Skrining Rutin Tahunan',
      description:
          'Pemeriksaan dasar yang ideal untuk pemantauan kesehatan rutin '
          'tahunan meliputi darah rutin, kolesterol, gula darah puasa, asam urat, '
          'dan konsultasi dokter umum.',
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
            'Tekanan Darah, Nadi & Pengukuran IMT',
          ],
        ),
        PackageStationGroup(
          order: 2,
          stationName: 'Laboratorium Dasar',
          items: [
            'Hematologi Lengkap (Hb, Leukosit, Trombosit, Hematokrit)',
            'Gula Darah Puasa',
            'Kolesterol Total & Asam Urat',
            'Urine Rutin',
          ],
        ),
        PackageStationGroup(
          order: 3,
          stationName: 'Review Dokter',
          items: [
            'Pemeriksaan Fisik Umum',
            'Laporan Hasil & Saran Gaya Hidup Sehat',
          ],
        ),
      ],
    ),
    McuPackage(
      id: 'pkg-exec-platinum',
      facilityId: 'fac-sentra-01',
      name: 'MCU Executive Platinum Plus',
      category: PackageCategory.executive,
      subtitle: 'USG Abdomen, Treadmill & Penanda Tumor',
      description:
          'Evaluasi eksekutif terlengkap dengan USG Whole Abdomen, uji latih '
          'jantung Treadmill, fungsi tiroid, hepatitis, penanda tumor dasar '
          '(CEA & AFP), serta konsultasi gizi dan dokter spesialis.',
      price: 2950000,
      originalPrice: 3450000,
      durationLabel: '± 4 jam',
      fastingLabel: '10–12 Jam',
      fastingHours: 12,
      isPopular: true,
      stations: [
        PackageStationGroup(
          order: 1,
          stationName: 'Pendaftaran, Visus & Tanda Vital',
          items: [
            'Anamnesis Riwayat Kesehatan & Komposisi Tubuh (BIA)',
            'Pemeriksaan Visus Mata & Tekanan Bola Mata (Tonometri)',
          ],
        ),
        PackageStationGroup(
          order: 2,
          stationName: 'Laboratorium Komprehensif',
          items: [
            'Hematologi Lengkap, LED & Golongan Darah',
            'Profil Lipid Lengkap, GDP, GD2PP & HbA1c',
            'Fungsi Hati Lengkap (SGOT, SGPT, Gamma-GT, Bilirubin, Albumin)',
            'Fungsi Ginjal (Ureum, Kreatinin, eGFR, Asam Urat) & Tiroid (TSHs)',
            'Skrining Hepatitis (HBsAg, Anti-HBs, Anti-HCV) & Tumor Marker (AFP, CEA)',
          ],
        ),
        PackageStationGroup(
          order: 3,
          stationName: 'Radiologi & USG Whole Abdomen',
          items: [
            'Rontgen Thorax PA Digital',
            'USG Abdomen Atas & Bawah (Hati, Empedu, Pankreas, Ginjal, Kandung Kemih)',
          ],
        ),
        PackageStationGroup(
          order: 4,
          stationName: 'Diagnostik Jantung (EKG & Treadmill)',
          items: [
            'EKG Istirahat 12 Lead',
            'Uji Latih Jantung (Treadmill Stress Test) bersama Dokter Sp.JP',
          ],
        ),
        PackageStationGroup(
          order: 5,
          stationName: 'Konsultasi Dokter MCU & Gizi',
          items: [
            'Pemeriksaan Fisik Menyeluruh',
            'Pembahasan Hasil Komprehensif & Rekomendasi Nutrisi',
          ],
        ),
      ],
    ),
    // -------------------------------------------------------------------------
    // 3. JANTUNG (Kardiovaskular & Stroke)
    // -------------------------------------------------------------------------
    McuPackage(
      id: 'pkg-jantung-sehat',
      facilityId: 'fac-sentra-01',
      name: 'Skrining Jantung & Pembuluh Darah',
      category: PackageCategory.jantung,
      subtitle: 'EKG, Treadmill, Echo & Profil Lipid',
      description:
          'Paket deteksi dini penyakit jantung koroner, gangguan irama jantung, '
          'dan evaluasi fungsi pompa jantung menggunakan Echocardiography serta '
          'Treadmill Test yang ditangani dokter spesialis jantung (Sp.JP).',
      price: 1850000,
      originalPrice: 2150000,
      durationLabel: '± 3 jam',
      fastingLabel: '10–12 Jam',
      fastingHours: 12,
      isPopular: true,
      stations: [
        PackageStationGroup(
          order: 1,
          stationName: 'Tanda Vital & Risiko Kardiovaskular',
          items: [
            'Tekanan Darah Dua Lengan, Nadi, Lingkar Perut & IMT',
            'Skoring Risiko Kardiovaskular Framingham',
          ],
        ),
        PackageStationGroup(
          order: 2,
          stationName: 'Laboratorium Kardio-Metabolik',
          items: [
            'Hematologi Lengkap & hs-CRP (Penanda Inflamasi Pembuluh Darah)',
            'Profil Lipid Lengkap (Kolesterol Total, LDL Direk, HDL, Trigliserida)',
            'Gula Darah Puasa, HbA1c, Ureum, Kreatinin & Elektrolit',
          ],
        ),
        PackageStationGroup(
          order: 3,
          stationName: 'EKG, Treadmill & Echocardiography',
          items: [
            'Rekam Jantung EKG 12 Lead & Rontgen Thorax',
            'USG Jantung (Transthoracic Echocardiography)',
            'Treadmill Stress Test',
          ],
        ),
        PackageStationGroup(
          order: 4,
          stationName: 'Konsultasi Spesialis Jantung',
          items: [
            'Evaluasi Fisik Kardiovaskular oleh Dokter Sp.JP',
            'Rekomendasi Pencegahan & Terapi Jantung',
          ],
        ),
      ],
    ),
    // -------------------------------------------------------------------------
    // 4. DIABETES & METABOLIK
    // -------------------------------------------------------------------------
    McuPackage(
      id: 'pkg-diabetes-lengkap',
      facilityId: 'fac-sentra-01',
      name: 'Panel Diabetes & Fungsi Ginjal',
      category: PackageCategory.diabetes,
      subtitle: 'GDP, GD2PP, HbA1c & Mikroalbuminuria',
      description:
          'Pemeriksaan terfokus untuk skrining prediabetes, evaluasi kendali '
          'gula darah 3 bulan terakhir (HbA1c), serta deteksi dini komplikasi '
          'nefropati diabetik pada ginjal dan pembuluh darah.',
      price: 690000,
      originalPrice: 820000,
      durationLabel: '± 2,5 jam',
      fastingLabel: '10–12 Jam',
      fastingHours: 12,
      isPopular: true,
      stations: [
        PackageStationGroup(
          order: 1,
          stationName: 'Pendaftaran & Pemeriksaan Kaki Diabetik',
          items: [
            'Tekanan Darah, IMT & Lingkar Pinggang',
            'Skrining Neuropati Perifer & Kesehatan Kaki',
          ],
        ),
        PackageStationGroup(
          order: 2,
          stationName: 'Laboratorium Gula Darah & Ginjal',
          items: [
            'Gula Darah Puasa & Gula Darah 2 Jam Setelah Makan (GD2PP)',
            'HbA1c (Rata-Rata Gula Darah 3 Bulan)',
            'Profil Lipid (Kolesterol Total, LDL, HDL, Trigliserida)',
            'Ureum, Kreatinin, eGFR & Rasio Albumin-Kreatinin Urine (ACR)',
          ],
        ),
        PackageStationGroup(
          order: 3,
          stationName: 'Konsultasi Dokter & Edukasi Pola Makan',
          items: [
            'Evaluasi Risiko Metabolik oleh Dokter',
            'Panduan Diet Diabetes Harian',
          ],
        ),
      ],
    ),
    // -------------------------------------------------------------------------
    // 5. PRA-NIKAH
    // -------------------------------------------------------------------------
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
            'Pengukuran Antropometri & Status Gizi',
          ],
        ),
        PackageStationGroup(
          order: 2,
          stationName: 'Laboratorium Pra-Nikah',
          items: [
            'Hematologi Lengkap, Gambaran Darah Tepi & Golongan Darah (ABO + Rhesus)',
            'Skrining HBsAg, Anti-HBs, Anti-HIV & VDRL/TPHA',
            'Gula Darah Puasa & Urine Lengkap',
          ],
        ),
        PackageStationGroup(
          order: 3,
          stationName: 'Radiologi & Konsultasi Dokter',
          items: [
            'Rontgen Thorax PA',
            'Konsultasi Kesehatan Reproduksi & Surat Keterangan Pra-Nikah',
          ],
        ),
      ],
    ),
    // -------------------------------------------------------------------------
    // 6. KORPORAT, CPNS/BUMN & K3
    // -------------------------------------------------------------------------
    McuPackage(
      id: 'pkg-korporat-cpns',
      facilityId: 'fac-sentra-01',
      name: 'MCU Pemberkasan CPNS / BUMN',
      category: PackageCategory.korporat,
      subtitle: 'Surat Sehat Jasmani, Rohani & Bebas Narkoba',
      description:
          'Paket resmi pemberkasan kelulusan CPNS, PPPK, BUMN, dan instansi '
          'meliputi pemeriksaan fisik jasmani, tes kesehatan jiwa (MMPI-2 + '
          'wawancara Sp.KJ), serta tes urine bebas NAPZA 6 parameter.',
      price: 650000,
      originalPrice: 780000,
      durationLabel: '± 2,5 jam',
      fastingLabel: 'Tanpa Puasa',
      fastingHours: 0,
      isPopular: true,
      stations: [
        PackageStationGroup(
          order: 1,
          stationName: 'Pemeriksaan Jasmani & Buta Warna',
          items: [
            'Tanda Vital, Tinggi/Berat Badan & Pemeriksaan Fisik Dokter',
            'Tes Visus Mata & Buta Warna (Ishihara)',
          ],
        ),
        PackageStationGroup(
          order: 2,
          stationName: 'Laboratorium Bebas Narkoba (6 Parameter)',
          items: [
            'Amphetamine, Methamphetamine, Morphine/Opiates',
            'THC (Ganja), Benzodiazepines & Cocaine',
          ],
        ),
        PackageStationGroup(
          order: 3,
          stationName: 'Tes Kesehatan Rohani (MMPI & Sp.KJ)',
          items: [
            'Tes Psikometri MMPI-2 Terkomputerisasi',
            'Wawancara Psikiatri & Penerbitan 3 Surat Keterangan Resmi RS',
          ],
        ),
      ],
    ),
    // -------------------------------------------------------------------------
    // 7. WANITA
    // -------------------------------------------------------------------------
    McuPackage(
      id: 'pkg-wanita-serviks',
      facilityId: 'fac-sentra-01',
      name: 'Skrining Kanker Payudara & Serviks',
      category: PackageCategory.wanita,
      subtitle: 'USG Mammae Bilateral & ThinPrep Pap Smear',
      description:
          'Deteksi dini dua risiko keganasan tersering pada wanita melalui '
          'pencitraan USG Payudara (Mammae) kiri-kanan dan pemeriksaan sitologi '
          'serviks berbasis cairan (Liquid-Based Pap Smear) yang akurat dan nyaman.',
      price: 1250000,
      originalPrice: 1480000,
      durationLabel: '± 2 jam',
      fastingLabel: 'Tanpa Puasa',
      fastingHours: 0,
      isPopular: true,
      stations: [
        PackageStationGroup(
          order: 1,
          stationName: 'Pendaftaran & Anamnesis Kewanitaan',
          items: [
            'Tanda Vital & Riwayat Siklus Menstruasi/Keluarga',
            'Pemeriksaan Payudara Klinis (SADANIS)',
          ],
        ),
        PackageStationGroup(
          order: 2,
          stationName: 'USG Mammae & Pengambilan Sampel Serviks',
          items: [
            'USG Mammae Bilateral & Aksila oleh Dokter Spesialis Radiologi',
            'Pengambilan Sampel ThinPrep Liquid-Based Cytology (Pap Smear)',
          ],
        ),
        PackageStationGroup(
          order: 3,
          stationName: 'Konsultasi Dokter Spesialis Obgyn',
          items: [
            'Evaluasi Hasil Pemeriksaan Kewanitaan',
            'Edukasi Pencegahan & Vaksinasi HPV',
          ],
        ),
      ],
    ),
    // -------------------------------------------------------------------------
    // 8. LANSIA & HAJI/UMRAH
    // -------------------------------------------------------------------------
    McuPackage(
      id: 'pkg-haji-umrah',
      facilityId: 'fac-sentra-01',
      name: 'MCU Istitha\'ah Haji & Umrah',
      category: PackageCategory.lansia,
      subtitle: 'Standar Kemenkes, EKG, Rontgen & HbA1c',
      description:
          'Pemeriksaan kesiapan fisik jamaah Haji dan Umrah mengacu standar '
          'istitha\'ah kesehatan meliputi hematologi, metabolik lengkap, fungsi '
          'hati & ginjal, rontgen paru, serta rekam jantung EKG.',
      price: 950000,
      originalPrice: 1150000,
      durationLabel: '± 2,5 jam',
      fastingLabel: '10–12 Jam',
      fastingHours: 12,
      isPopular: true,
      stations: [
        PackageStationGroup(
          order: 1,
          stationName: 'Pendaftaran & Kebugaran Fisik',
          items: [
            'Tanda Vital, Saturasi Oksigen & Antropometri',
            'Penilaian Kemandirian Aktivitas Harian',
          ],
        ),
        PackageStationGroup(
          order: 2,
          stationName: 'Laboratorium Lengkap Jamaah',
          items: [
            'Hematologi Lengkap & Golongan Darah',
            'GDP, GD2PP, HbA1c & Profil Lipid Lengkap',
            'SGOT, SGPT, Ureum, Kreatinin, Asam Urat & Urine Lengkap',
          ],
        ),
        PackageStationGroup(
          order: 3,
          stationName: 'Radiologi, EKG & Review Dokter',
          items: [
            'Rontgen Thorax PA & EKG 12 Lead',
            'Pemeriksaan Fisik & Rekomendasi Kesiapan Ibadah',
          ],
        ),
      ],
    ),

    // =========================================================================
    // PAKET KATALOG TAMBAHAN PER KATEGORI
    // =========================================================================
    McuPackage(
      id: 'pkg-basic-silver',
      facilityId: 'fac-sentra-01',
      name: 'MCU Silver Lengkap',
      category: PackageCategory.basic,
      subtitle: 'Darah Lengkap, Ginjal, Hati & Rontgen',
      description:
          'Pilihan seimbang untuk memeriksa kesehatan metabolik, fungsi hati, '
          'fungsi ginjal, dan rontgen paru dengan durasi singkat.',
      price: 750000,
      originalPrice: 920000,
      durationLabel: '± 2 jam',
      fastingLabel: '10–12 Jam',
      fastingHours: 12,
      isPopular: false,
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
    McuPackage(
      id: 'pkg-basic-pelajar',
      facilityId: 'fac-sentra-01',
      name: 'MCU Pelajar & Mahasiswa Baru',
      category: PackageCategory.basic,
      subtitle: 'Surat Sehat, Buta Warna & Narkoba 3 Parameter',
      description:
          'Paket praktis untuk persyaratan masuk perguruan tinggi, beasiswa, '
          'atau asrama meliputi pemeriksaan fisik dokter, tes buta warna, '
          'hematologi dasar, dan surat keterangan bebas narkoba.',
      price: 385000,
      originalPrice: 460000,
      durationLabel: '± 1 jam',
      fastingLabel: 'Tanpa Puasa',
      fastingHours: 0,
      isPopular: false,
      stations: [
        PackageStationGroup(
          order: 1,
          stationName: 'Tanda Vital & Visus Mata',
          items: [
            'Tekanan Darah, Tinggi & Berat Badan',
            'Tes Ketajaman Penglihatan & Buta Warna (Ishihara)',
          ],
        ),
        PackageStationGroup(
          order: 2,
          stationName: 'Laboratorium Dasar & NAPZA',
          items: [
            'Hematologi Rutin & Golongan Darah',
            'Tes Urine Narkoba 3 Parameter (AMP, THC, MOP)',
          ],
        ),
        PackageStationGroup(
          order: 3,
          stationName: 'Pemeriksaan Dokter & Surat Sehat',
          items: [
            'Pemeriksaan Fisik Umum',
            'Penerbitan Surat Keterangan Sehat & Bebas Buta Warna',
          ],
        ),
      ],
    ),
    McuPackage(
      id: 'pkg-exec-sapphire',
      facilityId: 'fac-sentra-01',
      name: 'MCU Executive Sapphire VIP',
      category: PackageCategory.executive,
      subtitle: 'Skrining Menyeluruh, Echo, Spirometri & Audiometri',
      description:
          'Pemeriksaan eksekutif kelas VIP dengan evaluasi menyeluruh fungsi '
          'jantung (Echo + Treadmill), fungsi paru (Spirometri), pendengaran '
          '(Audiometri), USG Whole Abdomen, vitamin D, dan penanda tumor lengkap.',
      price: 4250000,
      originalPrice: 4900000,
      durationLabel: '± 4,5 jam',
      fastingLabel: '10–12 Jam',
      fastingHours: 12,
      isPopular: false,
      stations: [
        PackageStationGroup(
          order: 1,
          stationName: 'Registrasi Lounge VIP & Antropometri',
          items: [
            'Tanda Vital, Visus, Tonometri & Analisis Komposisi Tubuh',
            'Audiometri Nada Murni & Spirometri Fungsi Paru',
          ],
        ),
        PackageStationGroup(
          order: 2,
          stationName: 'Panel Laboratorium VIP',
          items: [
            'Hematologi Lengkap, Profil Lipid, GDP, GD2PP & HbA1c',
            'Fungsi Hati, Ginjal, Elektrolit, Vitamin D-25 OH & Tiroid (FT4, TSHs)',
            'Hepatitis Panel & Penanda Tumor (AFP, CEA, CA 19-9, PSA/CA-125)',
          ],
        ),
        PackageStationGroup(
          order: 3,
          stationName: 'Pencitraan Radiologi & USG',
          items: [
            'Rontgen Thorax PA Digital',
            'USG Whole Abdomen',
          ],
        ),
        PackageStationGroup(
          order: 4,
          stationName: 'Evaluasi Jantung Lengkap',
          items: [
            'EKG 12 Lead, Echocardiography & Treadmill Stress Test',
          ],
        ),
        PackageStationGroup(
          order: 5,
          stationName: 'Konsultasi Spesialis Penyakit Dalam',
          items: [
            'Review Komprehensif bersama Dokter Sp.PD',
            'Rencana Pemeliharaan Kesehatan Personal',
          ],
        ),
      ],
    ),
    McuPackage(
      id: 'pkg-jantung-stroke',
      facilityId: 'fac-sentra-01',
      name: 'Skrining Risiko Stroke & Hipertensi',
      category: PackageCategory.jantung,
      subtitle: 'USG Doppler Karotis, Koagulasi & Profil Lipid',
      description:
          'Dirancang bagi pasien dengan riwayat hipertensi, kolesterol tinggi, '
          'atau riwayat keluarga stroke melalui evaluasi aliran pembuluh darah '
          'leher (Doppler Karotis), kekentalan darah, dan rekam jantung.',
      price: 1650000,
      originalPrice: 1920000,
      durationLabel: '± 2,5 jam',
      fastingLabel: '10–12 Jam',
      fastingHours: 12,
      isPopular: false,
      stations: [
        PackageStationGroup(
          order: 1,
          stationName: 'Tanda Vital & Pemeriksaan Neurologis Dasar',
          items: [
            'Tekanan Darah Berulang, Nadi & IMT',
            'Penilaian Risiko Stroke (ABCD2 / CHA2DS2-VASc)',
          ],
        ),
        PackageStationGroup(
          order: 2,
          stationName: 'Laboratorium Vaskular & Koagulasi',
          items: [
            'Hematologi Lengkap, D-Dimer / Fibrinogen & Agregasi Trombosit',
            'Profil Lipid Lengkap, GDP, HbA1c, Asam Urat & Fungsi Ginjal',
          ],
        ),
        PackageStationGroup(
          order: 3,
          stationName: 'USG Doppler Karotis & EKG',
          items: [
            'USG Doppler Pembuluh Darah Leher (Intima-Media Thickness)',
            'EKG 12 Lead & Konsultasi Dokter Spesialis Saraf (Sp.N)',
          ],
        ),
      ],
    ),
    McuPackage(
      id: 'pkg-hati-hepatitis',
      facilityId: 'fac-sentra-01',
      name: 'Skrining Fungsi Hati & Hepatitis',
      category: PackageCategory.diabetes,
      subtitle: 'SGOT/SGPT, HBsAg, Anti-HBs, Anti-HCV & USG Hati',
      description:
          'Mendeteksi perlemakan hati (fatty liver), infeksi virus Hepatitis B '
          'dan C, serta kekebalan antibodi hepatitis disertai pencitraan USG '
          'hepatobilier.',
      price: 980000,
      originalPrice: 1150000,
      durationLabel: '± 2 jam',
      fastingLabel: '8–10 Jam',
      fastingHours: 10,
      isPopular: false,
      stations: [
        PackageStationGroup(
          order: 1,
          stationName: 'Pendaftaran & Antropometri',
          items: ['Tanda Vital, IMT & Lingkar Perut'],
        ),
        PackageStationGroup(
          order: 2,
          stationName: 'Laboratorium Hepatologi & Serologi',
          items: [
            'SGOT, SGPT, Gamma-GT, Fosfatase Alkali & Bilirubin Total/Direk',
            'HBsAg, Anti-HBs Kuantitatif & Anti-HCV',
            'Profil Lipid & Gula Darah Puasa',
          ],
        ),
        PackageStationGroup(
          order: 3,
          stationName: 'USG Hepatobilier & Review Dokter',
          items: [
            'USG Hati, Kandung Empedu & Limpa',
            'Konsultasi Hasil & Rekomendasi Vaksinasi Hepatitis B',
          ],
        ),
      ],
    ),
    McuPackage(
      id: 'pkg-pranikah-lengkap',
      facilityId: 'fac-sentra-01',
      name: 'MCU Pra-Nikah Premarital Gold (TORCH)',
      category: PackageCategory.praNikah,
      subtitle: 'TORCH, Skrining Thalassemia & Infeksi Menular',
      description:
          'Pemeriksaan pranikah mendalam yang mencakup skrining pembawa sifat '
          'Thalassemia (Elektroforesis Hb), infeksi TORCH, penyakit menular '
          'seksual, dan konsultasi persiapan kehamilan sehat.',
      price: 2250000,
      originalPrice: 2600000,
      durationLabel: '± 3 jam',
      fastingLabel: '8–10 Jam',
      fastingHours: 10,
      isPopular: false,
      stations: [
        PackageStationGroup(
          order: 1,
          stationName: 'Pendaftaran & Pemeriksaan Fisik',
          items: ['Tanda Vital, Status Gizi & Anamnesis Riwayat Genetik'],
        ),
        PackageStationGroup(
          order: 2,
          stationName: 'Laboratorium Thalassemia, TORCH & Serologi',
          items: [
            'Hematologi Lengkap, Ferritin & Analisis Hb (Elektroforesis Thalassemia)',
            'Golongan Darah ABO + Rhesus, Gula Darah Puasa & Urine Lengkap',
            'Panel TORCH (Toxoplasma, Rubella, CMV, HSV-2 IgG/IgM)',
            'HBsAg, Anti-HBs, Anti-HCV, Anti-HIV & VDRL/TPHA',
          ],
        ),
        PackageStationGroup(
          order: 3,
          stationName: 'Konsultasi Prakonsepsi',
          items: [
            'Evaluasi Medis Calon Pengantin',
            'Rekomendasi Suplementasi Asam Folat & Imunisasi Pra-Nikah',
          ],
        ),
      ],
    ),
    McuPackage(
      id: 'pkg-korporat-fit',
      facilityId: 'fac-sentra-01',
      name: 'MCU Korporat Fit-to-Work',
      category: PackageCategory.korporat,
      subtitle: 'Standar K3 & Evaluasi Kerja Karyawan',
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
            'Hematologi, Gula Darah Puasa, Fungsi Hati & Ginjal',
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
      id: 'pkg-korporat-industri',
      facilityId: 'fac-sentra-01',
      name: 'MCU K3 Industri (Audiometri & Spirometri)',
      category: PackageCategory.korporat,
      subtitle: 'Pendengaran, Fungsi Paru Kerja & Fisik Okupasi',
      description:
          'Pemeriksaan berkala pekerja manufaktur, tambang, dan lapangan '
          'dengan paparan bising atau debu sesuai regulasi Permenakertrans.',
      price: 1050000,
      originalPrice: 1250000,
      durationLabel: '± 2,5 jam',
      fastingLabel: '10–12 Jam',
      fastingHours: 12,
      isPopular: false,
      stations: [
        PackageStationGroup(
          order: 1,
          stationName: 'Tanda Vital, Visus & Buta Warna',
          items: ['Tekanan Darah, IMT, Visus Jauh-Dekat & Ishihara'],
        ),
        PackageStationGroup(
          order: 2,
          stationName: 'Audiometri & Spirometri Kerja',
          items: [
            'Audiometri Nada Murni di Ruang Kedap Suara',
            'Spirometri Kapasitas Fungsi Paru',
          ],
        ),
        PackageStationGroup(
          order: 3,
          stationName: 'Laboratorium, Rontgen & EKG',
          items: [
            'Hematologi, GDP, Lipid, SGOT/SGPT, Ureum/Kreatinin & Urine',
            'Rontgen Thorax PA & EKG 12 Lead',
          ],
        ),
        PackageStationGroup(
          order: 4,
          stationName: 'Evaluasi Kedokteran Okupasi',
          items: [
            'Pemeriksaan Fisik K3 & Rekomendasi Alat Pelindung Diri (APD)',
          ],
        ),
      ],
    ),
    McuPackage(
      id: 'pkg-korporat-food',
      facilityId: 'fac-sentra-01',
      name: 'Skrining Penjamah Makanan (Food Handler)',
      category: PackageCategory.korporat,
      subtitle: 'Rectal Swab, HBsAg, Feses Rutin & Thorax',
      description:
          'Paket wajib berkala 6 bulanan untuk staf dapur rumah sakit, hotel, '
          'restoran, dan katering sesuai standar higiene sanitasi Dinas Kesehatan.',
      price: 590000,
      originalPrice: 700000,
      durationLabel: '± 1,5 jam',
      fastingLabel: 'Tanpa Puasa',
      fastingHours: 0,
      isPopular: false,
      stations: [
        PackageStationGroup(
          order: 1,
          stationName: 'Pemeriksaan Fisik Higiene',
          items: [
            'Tanda Vital & Pemeriksaan Kesehatan Kulit, Kuku, THT & Mulut',
          ],
        ),
        PackageStationGroup(
          order: 2,
          stationName: 'Mikrobiologi & Laboratorium Sanitasi',
          items: [
            'Kultur Usap Dubur (Rectal Swab: Salmonella, Shigella, Vibrio)',
            'Pemeriksaan Feses Rutin (Telur Cacing & Amoeba) & HBsAg',
          ],
        ),
        PackageStationGroup(
          order: 3,
          stationName: 'Rontgen Thorax & Sertifikat Laik Sehat',
          items: [
            'Rontgen Thorax PA (Skrining TB Paru)',
            'Surat Keterangan Sehat Penjamah Makanan',
          ],
        ),
      ],
    ),
    McuPackage(
      id: 'pkg-wanita-promil',
      facilityId: 'fac-sentra-01',
      name: 'Paket Program Hamil & Kesuburan Wanita',
      category: PackageCategory.wanita,
      subtitle: 'Panel TORCH, Tiroid TSHs, Vitamin D & USG Obgyn',
      description:
          'Evaluasi kesiapan kehamilan bagi ibu yang merencanakan program hamil '
          'mencakup cadangan nutrisi, hormon tiroid, infeksi TORCH, serta USG '
          'kandungan oleh dokter Sp.OG.',
      price: 1950000,
      originalPrice: 2250000,
      durationLabel: '± 2 jam',
      fastingLabel: 'Tanpa Puasa',
      fastingHours: 0,
      isPopular: false,
      stations: [
        PackageStationGroup(
          order: 1,
          stationName: 'Pendaftaran & Tanda Vital',
          items: ['Tekanan Darah, Status Gizi (IMT) & Anamnesis Reproduksi'],
        ),
        PackageStationGroup(
          order: 2,
          stationName: 'Laboratorium Hormon, Nutrisi & TORCH',
          items: [
            'Hematologi Lengkap, Ferritin & Vitamin D-25 OH',
            'Fungsi Tiroid (TSHs & FT4) serta Gula Darah Sewaktu/HbA1c',
            'Toxoplasma IgG/IgM, Rubella IgG/IgM, CMV IgG/IgM & HBsAg',
          ],
        ),
        PackageStationGroup(
          order: 3,
          stationName: 'USG Kandungan & Konsultasi Sp.OG',
          items: [
            'USG Ginekologi (Abdomen / Transvaginal)',
            'Perencanaan Program Hamil bersama Dokter Sp.OG',
          ],
        ),
      ],
    ),
    McuPackage(
      id: 'pkg-lansia-emas',
      facilityId: 'fac-sentra-01',
      name: 'MCU Usia Emas (Geriatri 50+)',
      category: PackageCategory.lansia,
      subtitle: 'Jantung, Ginjal, Vitamin D, Tulang & Memori',
      description:
          'Pemeriksaan menyeluruh yang ramah lansia untuk memantau kesehatan '
          'jantung, fungsi ginjal, kepadatan tulang, keseimbangan elektrolit, '
          'vitamin D, serta fungsi kognitif dan risiko jatuh.',
      price: 1680000,
      originalPrice: 1950000,
      durationLabel: '± 3 jam',
      fastingLabel: '10–12 Jam',
      fastingHours: 12,
      isPopular: false,
      stations: [
        PackageStationGroup(
          order: 1,
          stationName: 'Asesmen Geriatri & Risiko Jatuh',
          items: [
            'Tekanan Darah Berbaring/Duduk, Saturasi Oksigen & Gizi Lansia',
            'Skrining Memori (MMSE) & Keseimbangan Gerak',
          ],
        ),
        PackageStationGroup(
          order: 2,
          stationName: 'Laboratorium Geriatri & Tulang',
          items: [
            'Hematologi Lengkap, GDP, HbA1c & Profil Lipid Lengkap',
            'Ureum, Kreatinin, eGFR, Asam Urat, SGOT & SGPT',
            'Kalsium, Elektrolit (Na, K, Cl), Vitamin D-25 OH & TSHs',
            'Urine Lengkap',
          ],
        ),
        PackageStationGroup(
          order: 3,
          stationName: 'Radiologi, EKG & Konsultasi Dokter',
          items: [
            'Rontgen Thorax PA & EKG 12 Lead',
            'Konsultasi Menyeluruh & Evaluasi Polifarmasi Obat Rutin',
          ],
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

    McuPackage? pkg;
    for (final item in _seedPackages) {
      if (item.id == packageId) {
        pkg = item;
        break;
      }
    }

    final items = List<PreparationItem>.from(_basePreparations);

    if (pkg != null) {
      if (pkg.fastingHours == 0) {
        items.add(
          const PreparationItem(
            id: 'prep-no-fasting',
            text: 'Paket ini tidak memerlukan puasa makan maupun minum',
            sortOrder: 6,
          ),
        );
      }
      if (pkg.id == 'pkg-wanita-serviks') {
        items.add(
          const PreparationItem(
            id: 'prep-papsmear',
            text:
                'Pastikan tidak sedang menstruasi (ideal hari ke-8 s.d. ke-14 siklus) dan hindari pembersih vagina 48 jam sebelum Pap Smear',
            sortOrder: 7,
          ),
        );
      }
      if (pkg.id == 'pkg-exec-platinum' ||
          pkg.id == 'pkg-exec-sapphire' ||
          pkg.id == 'pkg-jantung-sehat') {
        items.add(
          const PreparationItem(
            id: 'prep-treadmill',
            text: 'Bawa sepatu olahraga dan pakaian nyaman untuk pemeriksaan Treadmill',
            sortOrder: 7,
          ),
        );
      }
      if (pkg.id == 'pkg-korporat-industri' || pkg.id == 'pkg-exec-sapphire') {
        items.add(
          const PreparationItem(
            id: 'prep-audiometri',
            text: 'Hindari paparan suara bising atau penggunaan earphone 12 jam sebelum tes Audiometri',
            sortOrder: 8,
          ),
        );
      }
    }

    items.sort((a, b) => a.sortOrder.compareTo(b.sortOrder));
    return List<PreparationItem>.unmodifiable(items);
  }
}
