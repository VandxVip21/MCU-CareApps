import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mcu_care/core/config/app_config.dart';
import 'package:mcu_care/core/router/app_routes.dart';
import 'package:mcu_care/core/theme/app_colors.dart';
import 'package:mcu_care/features/auth/data/mock_auth_repository.dart';
import 'package:mcu_care/features/auth/models/patient_profile.dart';
import 'package:mcu_care/features/booking/data/mock_booking_repository.dart';
import 'package:mcu_care/features/clinic/data/mock_facility_repository.dart';
import 'package:mcu_care/features/clinic/models/facility.dart';
import 'package:mcu_care/features/home/data/mock_notification_repository.dart';
import 'package:mcu_care/features/home/data/mock_package_repository.dart';
import 'package:mcu_care/features/results/data/mock_result_document_repository.dart';
import 'package:mcu_care/features/results/data/mock_result_repository.dart';
import 'package:mcu_care/features/results/data/result_document_repository.dart';
import 'package:mcu_care/features/results/models/pdf_content.dart';
import 'package:mcu_care/features/results/utils/pdf_sharer.dart';
import 'package:mcu_care/main.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:shared_preferences/shared_preferences.dart';

class _FakePdfSharer implements PdfSharer {
  final List<({Uint8List bytes, String filename})> calls = [];
  bool shouldThrow = false;

  @override
  Future<void> sharePdf({
    required Uint8List bytes,
    required String filename,
  }) async {
    if (shouldThrow) {
      throw Exception('Simulasi gagal berbagi');
    }
    calls.add((bytes: bytes, filename: filename));
  }
}

class _ControllableResultDocumentRepository
    implements ResultDocumentRepository {
  Completer<Uint8List>? nextCompleter;
  bool shouldThrow = false;
  final List<String> requestedBookingIds = [];

  @override
  Future<Uint8List> getResultPdf(String bookingId) async {
    requestedBookingIds.add(bookingId);
    if (nextCompleter != null) {
      return nextCompleter!.future;
    }
    if (shouldThrow) {
      throw Exception('Gagal menyusun PDF');
    }
    return Uint8List.fromList(utf8.encode('%PDF-1.4\n%fake\n'));
  }
}

Future<(pw.Font, pw.Font)> _loadDiskNotoFonts() async {
  final regularBytes =
      await File('assets/fonts/NotoSans-Regular.ttf').readAsBytes();
  final boldBytes = await File('assets/fonts/NotoSans-Bold.ttf').readAsBytes();
  return (
    pw.Font.ttf(ByteData.sublistView(regularBytes)),
    pw.Font.ttf(ByteData.sublistView(boldBytes)),
  );
}

void main() {
  setUpAll(() async {
    GoogleFonts.config.allowRuntimeFetching = false;
    await initializeDateFormatting('id_ID');
  });

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  final samplePatient = PatientProfile(
    id: 'pat-contoh-001',
    name: 'Budi Pratama',
    nik: '3279011508920004',
    dob: DateTime(1992, 8, 15),
    gender: Gender.M,
    phone: '081234567890',
  );

  const sampleFacility = Facility(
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

  group('Tahap F5b: PdfContent & MockResultDocumentRepository', () {
    test(
        'PdfContent masks NIK, builds verifyUrl = verifyBaseUrl + "/" + token, and marks abnormal rows',
        () async {
      final resultRepo = MockResultRepository(simulatedDelay: Duration.zero);
      final bundle = await resultRepo.getPublishedResult(
        bookingId: 'bkg-hist-2026-01',
        patientId: samplePatient.id,
      );
      expect(bundle, isNotNull);

      final content = PdfContent.fromData(
        bundle: bundle!,
        patient: samplePatient,
        facility: sampleFacility,
      );

      // NIK tersamarkan via formatNikMasked, tidak boleh NIK utuh
      expect(content.nikMasked, '3279 •••• •••• 0004');
      expect(content.nikMasked, isNot(contains('01150892')));

      // Tautan verifikasi = verifyBaseUrl + "/" + token
      expect(
        content.verifyUrl,
        '${AppConfig.verifyBaseUrl}/${bundle.conclusion.pdfVerifyToken}',
      );
      expect(content.verifyShortCode, isNotEmpty);

      // Baris abnormal ditandai, baris normal tidak ditandai
      final allRows = content.categories.expand((c) => c.rows).toList();
      final abnormalRows = allRows.where((r) => r.isAbnormal).toList();
      final normalRows = allRows.where((r) => !r.isAbnormal).toList();
      expect(abnormalRows.length, 4);
      expect(normalRows, isNotEmpty);
      expect(
        abnormalRows.map((r) => r.flagLabel),
        containsAll(['Rendah', 'Tinggi', 'Kritis']),
      );
      expect(normalRows.every((r) => r.flagLabel == 'Normal'), isTrue);
    });

    test(
        'QR payload equals verifyUrl exactly and contains neither NIK nor patient name',
        () async {
      final resultRepo = MockResultRepository(simulatedDelay: Duration.zero);
      final bundle = await resultRepo.getPublishedResult(
        bookingId: 'bkg-hist-2026-01',
        patientId: samplePatient.id,
      );
      final content = PdfContent.fromData(
        bundle: bundle!,
        patient: samplePatient,
        facility: sampleFacility,
      );

      expect(content.qrPayload, content.verifyUrl);
      expect(content.qrPayload, isNot(contains(samplePatient.nik)));
      expect(content.qrPayload, isNot(contains('3279')));
      expect(content.qrPayload, isNot(contains('0004')));
      expect(
        content.qrPayload.toLowerCase(),
        isNot(contains(samplePatient.name.toLowerCase())),
      );
      expect(content.qrPayload.toLowerCase(), isNot(contains('budi')));
    });

    test(
        'signature block places QR immediately above doctor name and omits signature image & "(tanda tangan)" text when absent',
        () async {
      final resultRepo = MockResultRepository(simulatedDelay: Duration.zero);
      final docRepo = MockResultDocumentRepository(
        resultRepository: resultRepo,
        getActiveFacility: () => sampleFacility,
        getCurrentPatient: () => samplePatient,
        fontLoader: _loadDiskNotoFonts,
      );

      final mockContent = await docRepo.buildPdfContent('bkg-hist-2026-01');
      expect(mockContent, isNotNull);

      // (a) Urutan elemen blok tanda tangan: label, tanggal, qr tepat sebelum nama, sip
      expect(mockContent!.signatureBlockOrder, const [
        PdfSignatureElement.label,
        PdfSignatureElement.tanggal,
        PdfSignatureElement.qr,
        PdfSignatureElement.nama,
        PdfSignatureElement.sip,
      ]);
      final qrIndex =
          mockContent.signatureBlockOrder.indexOf(PdfSignatureElement.qr);
      final namaIndex =
          mockContent.signatureBlockOrder.indexOf(PdfSignatureElement.nama);
      expect(namaIndex, qrIndex + 1);
      expect(mockContent.doctorSectionLabel, 'Dokter Penanggung Jawab');

      // (b) Tanpa gambar tanda tangan: elemen tandaTangan tidak ada dan tidak ada "(tanda tangan)"
      expect(mockContent.hasDoctorSignature, isFalse);
      expect(
        mockContent.signatureBlockOrder,
        isNot(contains(PdfSignatureElement.tandaTangan)),
      );
      final pdfBuilderSource =
          File('lib/features/results/data/result_pdf_builder.dart')
              .readAsStringSync();
      expect(pdfBuilderSource, isNot(contains('(tanda tangan)')));
      final pdfContentSource =
          File('lib/features/results/models/pdf_content.dart')
              .readAsStringSync();
      expect(pdfContentSource, isNot(contains('(tanda tangan)')));

      // Jika gambar tanda tangan ada, elemen tandaTangan berada sebelum QR & nama
      final bundle = await resultRepo.getPublishedResult(
        bookingId: 'bkg-hist-2026-01',
        patientId: samplePatient.id,
      );
      final withSigContent = PdfContent.fromData(
        bundle: bundle!,
        patient: samplePatient,
        facility: sampleFacility,
        doctorSignatureBytes: Uint8List.fromList([1, 2, 3, 4]),
      );
      expect(withSigContent.hasDoctorSignature, isTrue);
      expect(withSigContent.signatureBlockOrder, const [
        PdfSignatureElement.label,
        PdfSignatureElement.tanggal,
        PdfSignatureElement.tandaTangan,
        PdfSignatureElement.qr,
        PdfSignatureElement.nama,
        PdfSignatureElement.sip,
      ]);
    });

    test(
        'header logo placeholder extracts initials "MC" from "MCU-CARE CLINIC" and flags logo usage when logoBytes is present',
        () async {
      final resultRepo = MockResultRepository(simulatedDelay: Duration.zero);
      final bundle = await resultRepo.getPublishedResult(
        bookingId: 'bkg-hist-2026-01',
        patientId: samplePatient.id,
      );
      expect(bundle, isNotNull);

      // (c) Inisial placeholder dari displayName "MCU-CARE CLINIC" = "MC"
      expect(PdfContent.initialsFromDisplayName('MCU-CARE CLINIC'), 'MC');
      expect(PdfContent.initialsFromDisplayName('Sentra Medika'), 'SM');

      final noLogoContent = PdfContent.fromData(
        bundle: bundle!,
        patient: samplePatient,
        facility: sampleFacility,
      );
      expect(noLogoContent.clinicInitials, 'MC');
      expect(noLogoContent.hasClinicLogo, isFalse);

      // (d) Bila logoBytes ada, PdfContent menandai memakai logo
      final dummyPng1x1 = Uint8List.fromList(const [
        0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A, //
        0x00, 0x00, 0x00, 0x0D, 0x49, 0x48, 0x44, 0x52,
        0x00, 0x00, 0x00, 0x01, 0x00, 0x00, 0x00, 0x01,
        0x08, 0x06, 0x00, 0x00, 0x00, 0x1F, 0x15, 0xC4,
        0x89, 0x00, 0x00, 0x00, 0x0A, 0x49, 0x44, 0x41,
        0x54, 0x78, 0x9C, 0x63, 0x00, 0x01, 0x00, 0x00,
        0x05, 0x00, 0x01, 0x0D, 0x0A, 0x2D, 0xB4, 0x00,
        0x00, 0x00, 0x00, 0x49, 0x45, 0x4E, 0x44, 0xAE,
        0x42, 0x60, 0x82,
      ]);
      final withLogoRepo = MockResultDocumentRepository(
        resultRepository: resultRepo,
        getActiveFacility: () => sampleFacility,
        getCurrentPatient: () => samplePatient,
        logoBytesOverride: dummyPng1x1,
        fontLoader: _loadDiskNotoFonts,
      );
      final withLogoContent =
          await withLogoRepo.buildPdfContent('bkg-hist-2026-01');
      expect(withLogoContent!.hasClinicLogo, isTrue);
      expect(withLogoContent.logoBytes, equals(dummyPng1x1));

      final pdfWithLogoBytes =
          await withLogoRepo.getResultPdf('bkg-hist-2026-01');
      expect(pdfWithLogoBytes, isNotEmpty);
      expect(ascii.decode(pdfWithLogoBytes.sublist(0, 4)), '%PDF');
    });

    test('getResultPdf returns non-empty bytes starting with "%PDF"', () async {
      final resultRepo = MockResultRepository(simulatedDelay: Duration.zero);
      final docRepo = MockResultDocumentRepository(
        resultRepository: resultRepo,
        getActiveFacility: () => sampleFacility,
        getCurrentPatient: () => samplePatient,
        fontLoader: _loadDiskNotoFonts,
      );

      final bytes = await docRepo.getResultPdf('bkg-hist-2026-01');

      expect(bytes, isNotEmpty);
      expect(ascii.decode(bytes.sublist(0, 4)), '%PDF');
    });

    test('sample watermark is active when useMockData = true and off when false',
        () async {
      final resultRepo = MockResultRepository(simulatedDelay: Duration.zero);
      final mockDocRepo = MockResultDocumentRepository(
        resultRepository: resultRepo,
        getActiveFacility: () => sampleFacility,
        getCurrentPatient: () => samplePatient,
        useMockData: true,
        fontLoader: _loadDiskNotoFonts,
      );
      final prodDocRepo = MockResultDocumentRepository(
        resultRepository: resultRepo,
        getActiveFacility: () => sampleFacility,
        getCurrentPatient: () => samplePatient,
        useMockData: false,
        fontLoader: _loadDiskNotoFonts,
      );

      final mockContent = await mockDocRepo.buildPdfContent('bkg-hist-2026-01');
      final prodContent = await prodDocRepo.buildPdfContent('bkg-hist-2026-01');

      expect(AppConfig.useMockData, isFalse);
      expect(mockContent!.showSampleWatermark, isTrue);
      expect(mockContent.watermarkText, 'CONTOH - BUKAN DOKUMEN RESMI');
      expect(prodContent!.showSampleWatermark, isFalse);
    });

    test('revised line on PdfContent appears ONLY when isRevised is true',
        () async {
      final resultRepo = MockResultRepository(simulatedDelay: Duration.zero);
      final revisedBundle = await resultRepo.getPublishedResult(
        bookingId: 'bkg-hist-2026-01',
        patientId: samplePatient.id,
      );
      final unrevisedBundle = await resultRepo.getPublishedResult(
        bookingId: 'bkg-hist-2025-01',
        patientId: samplePatient.id,
      );

      final revisedContent = PdfContent.fromData(
        bundle: revisedBundle!,
        patient: samplePatient,
        facility: sampleFacility,
      );
      final unrevisedContent = PdfContent.fromData(
        bundle: unrevisedBundle!,
        patient: samplePatient,
        facility: sampleFacility,
      );

      expect(revisedContent.isRevised, isTrue);
      expect(revisedContent.revisedLine, startsWith('Direvisi pada '));

      expect(unrevisedContent.isRevised, isFalse);
      expect(unrevisedContent.revisedLine, isNull);
    });

    test('no monospace TextStyle or monospace PDF font exists in lib/', () {
      final libDir = Directory('lib');
      final dartFiles = libDir
          .listSync(recursive: true)
          .whereType<File>()
          .where((f) => f.path.endsWith('.dart'));

      final forbiddenPatterns = [
        RegExp(r'jetBrainsMono', caseSensitive: false),
        RegExp(r'spaceMono', caseSensitive: false),
        RegExp(r'robotoMono', caseSensitive: false),
        RegExp(r"fontFamily\s*:\s*'monospace'"),
        RegExp(r'AppTheme\.mono\b'),
        RegExp(r'pw\.Font\.courier', caseSensitive: false),
      ];

      for (final file in dartFiles) {
        final content = file.readAsStringSync();
        for (final pattern in forbiddenPatterns) {
          expect(
            pattern.hasMatch(content),
            isFalse,
            reason:
                'Ditemukan pola monospace "${pattern.pattern}" pada ${file.path}',
          );
        }
      }
    });
  });

  group('Tahap F5b: ResultDetailScreen PDF download/share bar & a11y', () {
    Future<void> loginToApp(
      WidgetTester tester, {
      required DateTime fixedNow,
      required MockPackageRepository packageRepo,
      required MockBookingRepository bookingRepo,
      required MockNotificationRepository notificationRepo,
      required MockResultRepository resultRepo,
      required ResultDocumentRepository resultDocRepo,
      required PdfSharer pdfSharer,
      String? initialLocation,
    }) async {
      await tester.pumpWidget(
        McuCareApp(
          clock: () => fixedNow,
          facilityRepository:
              MockFacilityRepository(simulatedDelay: Duration.zero),
          authRepository: MockAuthRepository(simulatedDelay: Duration.zero),
          packageRepository: packageRepo,
          bookingRepository: bookingRepo,
          notificationRepository: notificationRepo,
          resultRepository: resultRepo,
          resultDocumentRepository: resultDocRepo,
          pdfSharer: pdfSharer,
          initialLocation: initialLocation,
        ),
      );
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextFormField).first, 'SENTRA01');
      await tester.tap(find.text('Lanjutkan'));
      await tester.pumpAndSettle();

      final fields = find.byType(TextFormField);
      await tester.enterText(fields.at(0), '3279011508920004');
      await tester.enterText(fields.at(1), '246810');
      await tester.ensureVisible(find.byType(ElevatedButton));
      await tester.tap(find.byType(ElevatedButton));
      await tester.pumpAndSettle();
    }

    testWidgets(
        'PDF button shows loading then invokes PdfSharer with expected filename, handles retry on error, and meets tap-target & label guidelines',
        (WidgetTester tester) async {
      final fixedNow = DateTime(2026, 11, 24, 9, 0);
      final packageRepo = MockPackageRepository(simulatedDelay: Duration.zero);
      final bookingRepo = MockBookingRepository(
        simulatedDelay: Duration.zero,
        clock: () => fixedNow,
      );
      final notificationRepo =
          MockNotificationRepository(simulatedDelay: Duration.zero);
      final resultRepo = MockResultRepository(
        bookingRepository: bookingRepo,
        simulatedDelay: Duration.zero,
      );
      final controllableDocRepo = _ControllableResultDocumentRepository();
      final fakeSharer = _FakePdfSharer();

      await loginToApp(
        tester,
        fixedNow: fixedNow,
        packageRepo: packageRepo,
        bookingRepo: bookingRepo,
        notificationRepo: notificationRepo,
        resultRepo: resultRepo,
        resultDocRepo: controllableDocRepo,
        pdfSharer: fakeSharer,
      );

      // Buka Tab Hasil -> Detail Hasil terbaru
      await tester.tap(find.text('Hasil'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('MCU Executive Gold'));
      await tester.pumpAndSettle();

      // Tombol & label aksesibilitas wajib tersedia
      expect(find.text('Unduh / Bagikan PDF'), findsOneWidget);
      expect(
        find.bySemanticsLabel('Unduh atau bagikan hasil dalam bentuk PDF'),
        findsOneWidget,
      );
      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));

      // Tekan -> tombol masuk state loading lalu memanggil PdfSharer
      final completer = Completer<Uint8List>();
      controllableDocRepo.nextCompleter = completer;

      await tester.tap(find.text('Unduh / Bagikan PDF'));
      await tester.pump();

      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      expect(controllableDocRepo.requestedBookingIds, ['bkg-hist-2026-01']);

      final fakeBytes = Uint8List.fromList(utf8.encode('%PDF-1.4\n%ok\n'));
      completer.complete(fakeBytes);
      await tester.pumpAndSettle();

      expect(find.byType(CircularProgressIndicator), findsNothing);
      expect(fakeSharer.calls.length, 1);
      expect(fakeSharer.calls.first.filename, 'Hasil-MCU-MCU-261015-008.pdf');
      expect(fakeSharer.calls.first.bytes, fakeBytes);

      // Uji kondisi gagal -> snackbar jelas & tombol dapat dicoba lagi
      controllableDocRepo.nextCompleter = null;
      controllableDocRepo.shouldThrow = true;
      await tester.tap(find.text('Unduh / Bagikan PDF'));
      await tester.pumpAndSettle();

      expect(
        find.text('Gagal menyiapkan PDF hasil MCU. Silakan coba lagi.'),
        findsOneWidget,
      );

      // Coba lagi setelah pulih -> berhasil
      controllableDocRepo.shouldThrow = false;
      await tester.tap(find.text('Unduh / Bagikan PDF'));
      await tester.pumpAndSettle();
      expect(fakeSharer.calls.length, 2);
    });

    testWidgets(
        'PDF button does NOT appear when viewing a non-published booking',
        (WidgetTester tester) async {
      final fixedNow = DateTime(2026, 11, 24, 9, 0);
      final packageRepo = MockPackageRepository(simulatedDelay: Duration.zero);
      final bookingRepo = MockBookingRepository(
        simulatedDelay: Duration.zero,
        clock: () => fixedNow,
      );
      final notificationRepo =
          MockNotificationRepository(simulatedDelay: Duration.zero);
      final resultRepo = MockResultRepository(
        bookingRepository: bookingRepo,
        simulatedDelay: Duration.zero,
      );
      final controllableDocRepo = _ControllableResultDocumentRepository();
      final fakeSharer = _FakePdfSharer();

      final pkg =
          (await packageRepo.getPackages(facilityId: 'fac-sentra-01')).first;
      final slots =
          await bookingRepo.getAvailableSlots(facilityId: 'fac-sentra-01');
      final slot = slots.firstWhere(
        (s) => s.date.day == 25 && s.sessionLabel == '08:30 – 09:30',
      );
      final unpaidOrBooked = await bookingRepo.createBooking(
        facilityId: 'fac-sentra-01',
        patientId: 'pat-contoh-001',
        package: pkg,
        slot: slot,
      );

      await loginToApp(
        tester,
        fixedNow: fixedNow,
        packageRepo: packageRepo,
        bookingRepo: bookingRepo,
        notificationRepo: notificationRepo,
        resultRepo: resultRepo,
        resultDocRepo: controllableDocRepo,
        pdfSharer: fakeSharer,
      );

      // Navigasikan langsung ke Detail Hasil untuk booking yang masih berstatus booked
      final context = tester.element(find.text('Beranda').first);
      GoRouter.of(context).push(
        AppRoutes.resultDetailLocation(unpaidOrBooked.id),
      );
      await tester.pumpAndSettle();

      expect(find.text('Hasil Belum Tersedia'), findsOneWidget);
      expect(find.text('Unduh / Bagikan PDF'), findsNothing);
      expect(
        find.bySemanticsLabel('Unduh atau bagikan hasil dalam bentuk PDF'),
        findsNothing,
      );
    });
  });
}
