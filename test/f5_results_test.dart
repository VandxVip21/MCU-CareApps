import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mcu_care/core/router/app_routes.dart';
import 'package:mcu_care/core/widgets/status_badge.dart';
import 'package:mcu_care/features/auth/data/mock_auth_repository.dart';
import 'package:mcu_care/features/booking/data/mock_booking_repository.dart';
import 'package:mcu_care/features/booking/models/booking_models.dart';
import 'package:mcu_care/features/booking/providers/booking_provider.dart';
import 'package:mcu_care/features/clinic/data/mock_facility_repository.dart';
import 'package:mcu_care/features/home/data/mock_notification_repository.dart';
import 'package:mcu_care/features/home/data/mock_package_repository.dart';
import 'package:mcu_care/features/home/providers/notification_provider.dart';
import 'package:mcu_care/features/results/data/mock_result_repository.dart';
import 'package:mcu_care/features/results/models/result_models.dart';
import 'package:mcu_care/main.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUpAll(() async {
    GoogleFonts.config.allowRuntimeFetching = false;
    await initializeDateFormatting('id_ID');
  });

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('ResultRepository & Booking separation rules', () {
    test('getPublishedResult is null before published and populated after published',
        () async {
      final fixedNow = DateTime(2026, 11, 24, 9, 0);
      final packageRepo = MockPackageRepository(simulatedDelay: Duration.zero);
      final bookingRepo = MockBookingRepository(
        simulatedDelay: Duration.zero,
        clock: () => fixedNow,
      );
      final resultRepo = MockResultRepository(
        bookingRepository: bookingRepo,
        simulatedDelay: Duration.zero,
      );

      final pkg =
          (await packageRepo.getPackages(facilityId: 'fac-sentra-01')).first;
      final slots =
          await bookingRepo.getAvailableSlots(facilityId: 'fac-sentra-01');
      final slot = slots.firstWhere(
        (s) => s.date.day == 25 && s.sessionLabel == '08:30 – 09:30',
      );
      final booking = await bookingRepo.createBooking(
        facilityId: 'fac-sentra-01',
        patientId: 'pat-contoh-001',
        package: pkg,
        slot: slot,
      );

      // Sebelum published (booked, checkedIn, awaitingValidation) -> wajib null
      expect(
        await resultRepo.getPublishedResult(
          bookingId: booking.id,
          patientId: 'pat-contoh-001',
        ),
        isNull,
      );

      await bookingRepo.updateBookingStatusDev(
        booking.id,
        BookingStatus.awaitingValidation,
      );
      expect(
        await resultRepo.getPublishedResult(
          bookingId: booking.id,
          patientId: 'pat-contoh-001',
        ),
        isNull,
      );

      // Sesudah published -> hasil terisi
      await bookingRepo.validateDoctorDev(booking.id);
      final bundle = await resultRepo.getPublishedResult(
        bookingId: booking.id,
        patientId: 'pat-contoh-001',
      );
      expect(bundle, isNotNull);
      expect(bundle!.bookingId, booking.id);
      expect(bundle.results, isNotEmpty);
    });

    test(
        'published booking does not block new booking; published-unopened appears in activeBooking and disappears after viewed',
        () async {
      final fixedNow = DateTime(2026, 11, 24, 9, 0);
      final packageRepo = MockPackageRepository(simulatedDelay: Duration.zero);
      final bookingRepo = MockBookingRepository(
        simulatedDelay: Duration.zero,
        clock: () => fixedNow,
      );
      final bookingProvider = BookingProvider(repository: bookingRepo);

      final pkg =
          (await packageRepo.getPackages(facilityId: 'fac-sentra-01')).first;
      final slots =
          await bookingRepo.getAvailableSlots(facilityId: 'fac-sentra-01');
      final slot1 = slots.firstWhere(
        (s) => s.date.day == 25 && s.sessionLabel == '08:30 – 09:30',
      );
      final slot2 = slots.firstWhere(
        (s) => s.date.day == 26 && s.sessionLabel == '08:30 – 09:30',
      );

      bookingProvider.selectDate(slot1.date);
      bookingProvider.selectSlot(slot1);
      final firstBooking = await bookingProvider.confirmBooking(
        facilityId: 'fac-sentra-01',
        patientId: 'pat-contoh-001',
        package: pkg,
      );
      await bookingRepo.updateBookingStatusDev(
        firstBooking.id,
        BookingStatus.awaitingValidation,
      );
      await bookingRepo.validateDoctorDev(firstBooking.id);
      await bookingProvider.loadActiveBooking(
        facilityId: 'fac-sentra-01',
        patientId: 'pat-contoh-001',
      );

      // Published-belum-dibuka: tampil di activeBooking, TIDAK memblokir booking baru
      expect(bookingProvider.activeBooking?.id, firstBooking.id);
      expect(bookingProvider.blockingBooking, isNull);

      // Tandai sudah dibuka -> hilang dari activeBooking
      await bookingProvider.markResultViewed(firstBooking.id);
      expect(bookingProvider.activeBooking, isNull);

      // Uji pasien dengan booking published-BELUM-dibuka tetap bisa memesan baru
      final bookingRepo2 = MockBookingRepository(
        simulatedDelay: Duration.zero,
        clock: () => fixedNow,
      );
      final b1 = await bookingRepo2.createBooking(
        facilityId: 'fac-sentra-01',
        patientId: 'pat-contoh-001',
        package: pkg,
        slot: slot1,
      );
      await bookingRepo2.updateBookingStatusDev(
        b1.id,
        BookingStatus.awaitingValidation,
      );
      await bookingRepo2.validateDoctorDev(b1.id);

      // Harus berhasil membuat booking baru tanpa ActiveBookingExistsException
      final b2 = await bookingRepo2.createBooking(
        facilityId: 'fac-sentra-01',
        patientId: 'pat-contoh-001',
        package: pkg,
        slot: slot2,
      );
      expect(b2.id, isNot(b1.id));
      expect(b2.status, BookingStatus.booked);

      bookingProvider.dispose();
    });

    test('listPublishedSummaries sorts newest first and accurately counts abnormal parameters',
        () async {
      final resultRepo = MockResultRepository(simulatedDelay: Duration.zero);
      final summaries = await resultRepo.listPublishedSummaries(
        facilityId: 'fac-sentra-01',
        patientId: 'pat-contoh-001',
      );

      expect(summaries.length, 2);
      // Terbaru lebih dulu (2026-10-15 sebelum 2025-10-10)
      expect(summaries.first.examDate.isAfter(summaries.last.examDate), isTrue);
      expect(summaries.first.bookingId, 'bkg-hist-2026-01');
      expect(summaries.first.fitnessStatus, FitnessStatus.fitWithNote);
      expect(summaries.first.abnormalCount, 4); // 1 low + 2 high + 1 critical

      expect(summaries.last.bookingId, 'bkg-hist-2025-01');
      expect(summaries.last.fitnessStatus, FitnessStatus.fit);
      expect(summaries.last.abnormalCount, 0);
    });

    test('validateDoctorDev emits notification carrying /results/:bookingId route',
        () async {
      final fixedNow = DateTime(2026, 11, 24, 9, 0);
      final packageRepo = MockPackageRepository(simulatedDelay: Duration.zero);
      final bookingRepo = MockBookingRepository(
        simulatedDelay: Duration.zero,
        clock: () => fixedNow,
      );
      final notificationRepo = MockNotificationRepository(
        simulatedDelay: Duration.zero,
      );
      final notificationProvider = NotificationProvider(
        repository: notificationRepo,
      );
      final bookingProvider = BookingProvider(
        repository: bookingRepo,
        notificationRepository: notificationRepo,
        onAddNotification: notificationProvider.addLocalNotification,
      );

      final pkg =
          (await packageRepo.getPackages(facilityId: 'fac-sentra-01')).first;
      final slots =
          await bookingRepo.getAvailableSlots(facilityId: 'fac-sentra-01');
      final slot = slots.firstWhere(
        (s) => s.date.day == 25 && s.sessionLabel == '08:30 – 09:30',
      );
      bookingProvider.selectDate(slot.date);
      bookingProvider.selectSlot(slot);
      final created = await bookingProvider.confirmBooking(
        facilityId: 'fac-sentra-01',
        patientId: 'pat-contoh-001',
        package: pkg,
      );
      await bookingRepo.updateBookingStatusDev(
        created.id,
        BookingStatus.awaitingValidation,
      );
      await bookingProvider.loadActiveBooking(
        facilityId: 'fac-sentra-01',
        patientId: 'pat-contoh-001',
      );
      await bookingProvider.validateDoctorDev();

      final resultNotif = notificationProvider.items.firstWhere(
        (n) => n.body == 'Hasil MCU Anda sudah siap.',
      );
      expect(resultNotif.route, AppRoutes.resultDetailLocation(created.id));

      bookingProvider.dispose();
      notificationProvider.dispose();
    });
  });

  group('ResultsListScreen & ResultDetailScreen widget & privacy tests', () {
    Future<void> loginToHome(
      WidgetTester tester, {
      required DateTime fixedNow,
      required MockPackageRepository packageRepo,
      required MockBookingRepository bookingRepo,
      required MockNotificationRepository notificationRepo,
      required MockResultRepository resultRepo,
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
        'Tab Hasil, Detail Hasil (latest revised + older normal), Perlu Perhatian, flag texts, zero result values in SharedPreferences, Home card disappears after viewing, and a11y guidelines',
        (WidgetTester tester) async {
      final fixedNow = DateTime(2026, 11, 24, 9, 0);
      final packageRepo = MockPackageRepository(simulatedDelay: Duration.zero);
      final bookingRepo = MockBookingRepository(
        simulatedDelay: Duration.zero,
        clock: () => fixedNow,
      );
      final notificationRepo = MockNotificationRepository(
        simulatedDelay: Duration.zero,
      );
      final resultRepo = MockResultRepository(
        bookingRepository: bookingRepo,
        simulatedDelay: Duration.zero,
      );

      await loginToHome(
        tester,
        fixedNow: fixedNow,
        packageRepo: packageRepo,
        bookingRepo: bookingRepo,
        notificationRepo: notificationRepo,
        resultRepo: resultRepo,
      );

      // 1. Buka tab Hasil -> lihat 2 ringkasan riwayat
      await tester.tap(find.text('Hasil'));
      await tester.pumpAndSettle();

      expect(find.text('MCU Executive Gold'), findsOneWidget);
      expect(find.text('MCU Basic Sehat'), findsOneWidget);
      expect(find.text('Fit dengan Catatan'), findsOneWidget);
      expect(find.text('4 parameter perlu perhatian'), findsOneWidget);
      expect(find.text('Fit'), findsOneWidget);
      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));

      // 2. Buka hasil lama (semua normal, isRevised == false)
      await tester.tap(find.text('MCU Basic Sehat'));
      await tester.pumpAndSettle();

      expect(find.text('Detail Hasil'), findsOneWidget);
      expect(find.text('Fit'), findsOneWidget);
      // Tidak ada banner revisi & tidak ada bagian Perlu Perhatian
      expect(
        find.textContaining('Hasil ini telah diperbarui oleh dokter'),
        findsNothing,
      );
      expect(find.text('Perlu Perhatian'), findsNothing);
      expect(find.text('Semua Hasil'), findsOneWidget);
      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));

      // Kembali ke daftar Hasil
      await tester.tap(find.byTooltip('Kembali'));
      await tester.pumpAndSettle();

      // 3. Buka hasil terbaru (isRevised == true, 4 abnormal, 1 critical)
      await tester.tap(find.text('MCU Executive Gold'));
      await tester.pumpAndSettle();

      expect(
        find.textContaining('Hasil ini telah diperbarui oleh dokter pada'),
        findsOneWidget,
      );
      expect(find.text('KESIMPULAN DOKTER'), findsOneWidget);
      expect(find.text('Fit dengan Catatan'), findsOneWidget);
      expect(find.text('Perlu Perhatian'), findsOneWidget);
      expect(
        find.text(
          'Hasil jauh di luar rentang rujukan. Mohon hubungi klinik untuk penjelasan dokter.',
        ),
        findsOneWidget,
      );
      expect(find.text('Semua Hasil'), findsOneWidget);

      // Pastikan seluruh teks flag muncul eksplisit (Normal, Rendah, Tinggi, Kritis)
      expect(find.text(ResultFlag.low.label), findsAtLeastNWidgets(1));
      expect(find.text(ResultFlag.high.label), findsAtLeastNWidgets(1));
      expect(find.text(ResultFlag.critical.label), findsAtLeastNWidgets(1));
      expect(find.text(ResultFlag.normal.label), findsAtLeastNWidgets(1));

      // Pastikan semantics label lengkap tersedia untuk pembaca layar
      expect(
        find.bySemanticsLabel(
          'Gula Darah Puasa, 118 mg/dL, tinggi, rujukan 70 sampai 100',
        ),
        findsAtLeastNWidgets(1),
      );

      // Pastikan tombol Unduh / Bagikan PDF tampil pada booking published (Tahap F5b)
      expect(find.text('Unduh / Bagikan PDF'), findsOneWidget);

      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));

      // 4. PRIVASI: pastikan TIDAK ada nilai hasil medis di SharedPreferences
      final prefs = await SharedPreferences.getInstance();
      for (final key in prefs.getKeys()) {
        final raw = prefs.get(key).toString();
        expect(raw, isNot(contains('Trigliserida')));
        expect(raw, isNot(contains('540')));
        expect(raw, isNot(contains('Hemoglobin')));
        expect(raw, isNot(contains('Gula Darah Puasa')));
        expect(raw, isNot(contains('dr. Ratna')));
      }
      // Hanya ID booking yang boleh tersimpan di key viewedResultIds
      final viewedIds = prefs.getStringList(
        BookingProvider.viewedResultIdsStorageKey,
      );
      expect(viewedIds, containsAll(['bkg-hist-2025-01', 'bkg-hist-2026-01']));

      // Kembali ke tab Hasil -> uji status awaiting_validation & published -> kartu Beranda hilang setelah dibuka
      await tester.tap(find.byTooltip('Kembali'));
      await tester.pumpAndSettle();

      final element = tester.element(find.text('Hasil').first);
      final bookingProvider = element.read<BookingProvider>();
      final pkg =
          (await packageRepo.getPackages(facilityId: 'fac-sentra-01')).first;
      final slots =
          await bookingRepo.getAvailableSlots(facilityId: 'fac-sentra-01');
      final slot = slots.firstWhere(
        (s) => s.date.day == 25 && s.sessionLabel == '08:30 – 09:30',
      );

      bookingProvider.selectDate(slot.date);
      bookingProvider.selectSlot(slot);
      final sessionBooking = await bookingProvider.confirmBooking(
        facilityId: 'fac-sentra-01',
        patientId: 'pat-contoh-001',
        package: pkg,
      );
      await bookingRepo.updateBookingStatusDev(
        sessionBooking.id,
        BookingStatus.awaitingValidation,
      );
      await tester.pumpAndSettle();

      // Tab Hasil menampilkan kartu "Hasil sedang divalidasi dokter"
      expect(find.text('Hasil sedang divalidasi dokter'), findsOneWidget);

      // Validasi dokter -> pindah ke Beranda -> tampil kartu "Hasil MCU Anda sudah siap"
      await bookingProvider.validateDoctorDev();
      await tester.pumpAndSettle();

      await tester.tap(find.text('Beranda'));
      await tester.pumpAndSettle();
      expect(find.text('Hasil MCU Anda sudah siap'), findsOneWidget);
      expect(find.text('Lihat Hasil'), findsOneWidget);

      // Ketuk "Lihat Hasil" -> buka detail hasil -> kembali ke Beranda -> kartu hilang
      await tester.ensureVisible(find.text('Lihat Hasil'));
      await tester.tap(find.text('Lihat Hasil'));
      await tester.pumpAndSettle();
      expect(find.text('Detail Hasil'), findsOneWidget);

      await tester.tap(find.byTooltip('Kembali'));
      await tester.pumpAndSettle();
      expect(find.text('Hasil MCU Anda sudah siap'), findsNothing);
    });
  });
}
