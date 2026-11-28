import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mcu_care/features/auth/data/mock_auth_repository.dart';
import 'package:mcu_care/features/booking/data/mock_booking_repository.dart';
import 'package:mcu_care/features/booking/models/booking_models.dart';
import 'package:mcu_care/features/booking/providers/booking_provider.dart';
import 'package:mcu_care/features/clinic/data/mock_facility_repository.dart';
import 'package:mcu_care/features/home/data/mock_notification_repository.dart';
import 'package:mcu_care/features/home/data/mock_package_repository.dart';
import 'package:mcu_care/features/home/providers/notification_provider.dart';
import 'package:mcu_care/features/tracker/models/booking_station.dart';
import 'package:mcu_care/features/tracker/utils/tracker_estimator.dart';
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

  group('TrackerEstimator', () {
    test('waitMinutesForStation computes queueAhead x avgMinutes', () {
      expect(
        TrackerEstimator.waitMinutesForStation(queueAhead: 0, avgMinutes: 15),
        0,
      );
      expect(
        TrackerEstimator.waitMinutesForStation(queueAhead: 2, avgMinutes: 10),
        20,
      );
      expect(
        TrackerEstimator.waitMinutesForStation(queueAhead: 3, avgMinutes: 15),
        45,
      );
    });

    test('estimateCompletionTime computes accurate finish time with fixed clock',
        () {
      final fixedNow = DateTime(2026, 11, 24, 9, 0);
      final stationsWaiting = [
        const BookingStation(
          id: 's1',
          bookingId: 'b1',
          order: 1,
          stationName: 'Pos 1',
          room: 'Ruang 1',
          queueNo: 'A-01',
          status: StationStatus.waiting,
          avgMinutes: 10,
          queueAhead: 2, // tunggu = 2 * 10 = 20 mnt; durasi pos aktif = 10 mnt
        ),
        const BookingStation(
          id: 's2',
          bookingId: 'b1',
          order: 2,
          stationName: 'Pos 2',
          room: 'Ruang 2',
          queueNo: 'B-01',
          status: StationStatus.waiting,
          avgMinutes: 15,
          queueAhead: 1,
        ),
        const BookingStation(
          id: 's3',
          bookingId: 'b1',
          order: 3,
          stationName: 'Pos 3',
          room: 'Ruang 3',
          queueNo: 'C-01',
          status: StationStatus.waiting,
          avgMinutes: 20,
          queueAhead: 0,
        ),
      ];
      // Total = 20 (tunggu aktif) + 10 (durasi aktif) + 15 + 20 = 65 menit -> 10:05
      expect(
        TrackerEstimator.totalRemainingMinutes(
          stations: stationsWaiting,
          now: fixedNow,
        ),
        65,
      );
      expect(
        TrackerEstimator.estimateCompletionTime(
          stations: stationsWaiting,
          now: fixedNow,
        ),
        DateTime(2026, 11, 24, 10, 5),
      );

      // Saat pos 1 sudah inProgress selama 4 menit (sisa 6 mnt), pos 2 selesai, pos 3 20 mnt
      final stationsInProgress = [
        BookingStation(
          id: 's1',
          bookingId: 'b1',
          order: 1,
          stationName: 'Pos 1',
          room: 'Ruang 1',
          queueNo: 'A-01',
          status: StationStatus.inProgress,
          avgMinutes: 10,
          queueAhead: 0,
          startedAt: DateTime(2026, 11, 24, 8, 56),
        ),
        const BookingStation(
          id: 's2',
          bookingId: 'b1',
          order: 2,
          stationName: 'Pos 2',
          room: 'Ruang 2',
          queueNo: 'B-01',
          status: StationStatus.skipped,
          avgMinutes: 15,
          queueAhead: 0,
        ),
        const BookingStation(
          id: 's3',
          bookingId: 'b1',
          order: 3,
          stationName: 'Pos 3',
          room: 'Ruang 3',
          queueNo: 'C-01',
          status: StationStatus.waiting,
          avgMinutes: 20,
          queueAhead: 0,
        ),
      ];
      // Total = 0 (tunggu) + 6 (sisa aktif) + 20 (pos 3) = 26 menit -> 09:26
      expect(
        TrackerEstimator.estimateCompletionTime(
          stations: stationsInProgress,
          now: fixedNow,
        ),
        DateTime(2026, 11, 24, 9, 26),
      );
    });
  });

  group('Tracker transitions & in-app notifications', () {
    test(
        'strict station transitions reject invalid steps and emit Giliran Anda, awaiting_validation, and published notifications',
        () async {
      final fixedNow = DateTime(2026, 11, 23, 8, 30);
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
        (s) => s.date.day == 24 && s.sessionLabel == '08:30 – 09:30',
      );

      bookingProvider.selectDate(slot.date);
      bookingProvider.selectSlot(slot);
      await bookingProvider.confirmBooking(
        facilityId: 'fac-sentra-01',
        patientId: 'pat-contoh-001',
        package: pkg,
      );

      // Belum check-in -> mulai pos ditolak
      await expectLater(
        bookingProvider.startActiveStationDev(),
        throwsA(isA<InvalidTrackerTransitionException>()),
      );

      // Check-in
      await bookingProvider.checkInActiveBookingDev();

      // Belum mulai pos -> selesaikan pos ditolak (urutan kaku)
      await expectLater(
        bookingProvider.completeActiveStationDev(),
        throwsA(isA<InvalidTrackerTransitionException>()),
      );

      // Mulai pos pertama -> notifikasi "Giliran Anda" terbentuk
      final started = await bookingProvider.startActiveStationDev();
      expect(started.status, StationStatus.inProgress);
      expect(
        notificationProvider.items.any(
          (n) => n.body.contains(
            'Giliran Anda: menuju ${started.stationName} (${started.room})',
          ),
        ),
        isTrue,
      );

      // Validasi dokter sebelum semua pos selesai -> ditolak
      await expectLater(
        bookingProvider.validateDoctorDev(),
        throwsA(isA<InvalidTrackerTransitionException>()),
      );

      // Selesaikan pos 1, lewati sisa pos hingga awaitingValidation
      await bookingProvider.completeActiveStationDev();
      await bookingProvider.skipActiveStationDev();
      await bookingProvider.skipActiveStationDev();
      final awaiting = await bookingProvider.skipActiveStationDev();
      expect(awaiting.status, BookingStatus.awaitingValidation);
      expect(
        notificationProvider.items.any(
          (n) => n.body.contains('Pemeriksaan selesai. Menunggu validasi dokter.'),
        ),
        isTrue,
      );

      // Validasi dokter -> published + notifikasi Hasil MCU siap
      final published = await bookingProvider.validateDoctorDev();
      expect(published.status, BookingStatus.published);
      expect(
        notificationProvider.items.any(
          (n) => n.body.contains('Hasil MCU Anda sudah siap.'),
        ),
        isTrue,
      );

      bookingProvider.dispose();
      notificationProvider.dispose();
    });
  });

  group('TrackerScreen & Home Booking Aktif widget tests', () {
    Future<void> loginToHome(
      WidgetTester tester, {
      required DateTime fixedNow,
      required MockPackageRepository packageRepo,
      required MockBookingRepository bookingRepo,
      required MockNotificationRepository notificationRepo,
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
        'renders all booking statuses cleanly, shows text labels + Dilewati, read-only without advance buttons, updates Home card to Lihat Tracker, meets a11y guidelines',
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

      await loginToHome(
        tester,
        fixedNow: fixedNow,
        packageRepo: packageRepo,
        bookingRepo: bookingRepo,
        notificationRepo: notificationRepo,
      );

      // A. Tanpa booking aktif -> EmptyState "Belum ada pemeriksaan berlangsung"
      await tester.tap(find.text('Tracker'));
      await tester.pumpAndSettle();
      expect(find.text('Belum ada pemeriksaan berlangsung'), findsOneWidget);
      expect(find.text('Lihat Paket'), findsOneWidget);
      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));

      // Buat booking MCU Executive Gold (4 pos)
      await tester.tap(find.text('Lihat Paket'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('MCU Executive Gold'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Pesan'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('25 Nov'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('08:30 – 09:30'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Konfirmasi Booking'));
      await tester.tap(find.text('Konfirmasi Booking'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Kembali ke Beranda'));
      await tester.tap(find.text('Kembali ke Beranda'));
      await tester.pumpAndSettle();

      // B. Status booked -> "Anda belum check-in" + "Lihat E-Tiket"
      await tester.tap(find.text('Tracker'));
      await tester.pumpAndSettle();
      expect(find.text('Anda belum check-in'), findsOneWidget);
      expect(
        find.text('Tunjukkan QR tiket di loket untuk memulai.'),
        findsOneWidget,
      );
      expect(find.text('Lihat E-Tiket'), findsOneWidget);
      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));

      // Ambil BookingProvider dari konteks pohon widget untuk simulasi petugas
      final element = tester.element(find.text('Anda belum check-in'));
      final bookingProvider = element.read<BookingProvider>();

      // C1. Check-in -> Pos 1 menunggu
      await bookingProvider.checkInActiveBookingDev();
      await tester.pumpAndSettle();

      expect(find.text('SEKARANG'), findsOneWidget);
      expect(find.text('Menunggu dipanggil'), findsOneWidget);
      expect(find.text('Perkiraan Selesai'), findsOneWidget);
      expect(
        find.text('Perkiraan, dapat berubah sesuai kondisi antrean.'),
        findsOneWidget,
      );
      expect(find.text('Pos 1 dari 4'), findsOneWidget);
      expect(find.text('0 selesai'), findsOneWidget);
      expect(find.textContaining('0/4'), findsNothing);
      expect(find.text('Menunggu'), findsOneWidget);
      expect(find.text('Berikutnya'), findsNWidgets(3));

      // Pastikan TIDAK ADA tombol pemajuan pos di tab Tracker pasien
      expect(find.text('Mulai pos aktif'), findsNothing);
      expect(find.text('Selesaikan pos aktif'), findsNothing);
      expect(find.text('Lewati pos aktif'), findsNothing);
      expect(find.text('Validasi dokter'), findsNothing);

      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));

      // C2. Mulai pos 1 -> Selesaikan pos 1 -> Lewati pos 2 -> Mulai pos 3
      await bookingProvider.startActiveStationDev();
      await tester.pumpAndSettle();
      expect(find.text('Sedang diperiksa'), findsNWidgets(2)); // kartu Sekarang + timeline

      // Cek kartu Booking Aktif di Beranda menampilkan "Lihat Tracker" & "Sekarang: ..."
      await tester.tap(find.text('Beranda'));
      await tester.pumpAndSettle();
      expect(find.text('Lihat Tracker'), findsOneWidget);
      expect(
        find.textContaining('Sekarang: Pendaftaran & Tanda Vital'),
        findsOneWidget,
      );

      // Kembali ke Tracker lewat tombol Lihat Tracker
      await tester.ensureVisible(find.text('Lihat Tracker'));
      await tester.tap(find.text('Lihat Tracker'));
      await tester.pumpAndSettle();

      await bookingProvider.completeActiveStationDev();
      await bookingProvider.skipActiveStationDev();
      await bookingProvider.startActiveStationDev();
      await tester.pumpAndSettle();

      // Verifikasi teks status eksplisit pada timeline: Selesai, Dilewati, Sedang diperiksa, Berikutnya
      expect(find.textContaining('Selesai • 09:00 WIB'), findsOneWidget);
      expect(find.text('Dilewati'), findsOneWidget);
      expect(find.text('Sedang diperiksa'), findsNWidgets(2));
      expect(find.text('Berikutnya'), findsOneWidget);

      // D. Selesaikan pos 3 & lewati pos 4 -> awaitingValidation (2 done, 2 skipped)
      await bookingProvider.completeActiveStationDev();
      await bookingProvider.skipActiveStationDev();
      await tester.pumpAndSettle();

      expect(find.text('Menunggu Dokter'), findsOneWidget);
      expect(find.text('Semua pos telah dilalui'), findsOneWidget);
      expect(find.text('2 selesai · 2 dilewati'), findsOneWidget);
      expect(find.textContaining('4/4'), findsNothing);
      expect(
        find.bySemanticsLabel('2 dari 4 pos selesai, 2 dilewati'),
        findsOneWidget,
      );
      expect(find.text('Pemeriksaan selesai'), findsOneWidget);
      expect(
        find.text(
          'Menunggu validasi dokter. Hasil akan tersedia di tab Hasil setelah divalidasi.',
        ),
        findsOneWidget,
      );
      expect(find.text('Alur Pemeriksaan'), findsOneWidget);
      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));

      // E. Validasi dokter -> published -> kartu "Hasil sudah siap" + "Lihat Hasil"
      await bookingProvider.validateDoctorDev();
      await tester.pumpAndSettle();

      expect(find.text('Hasil Siap'), findsOneWidget);
      expect(find.text('Hasil sudah siap'), findsOneWidget);
      expect(find.text('Lihat Hasil'), findsOneWidget);
      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
    });

    testWidgets(
        'summary progress displays "2 selesai · 2 dilewati" without "4/4" and meets accessibility guidelines',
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
      await bookingRepo.updateBookingStatusDev(
        booking.id,
        BookingStatus.checkedIn,
      );
      await bookingRepo.startActiveStationDev(booking.id);
      await bookingRepo.completeActiveStationDev(booking.id); // pos 1 done
      await bookingRepo.skipActiveStationDev(booking.id); // pos 2 skipped
      await bookingRepo.startActiveStationDev(booking.id);
      await bookingRepo.completeActiveStationDev(booking.id); // pos 3 done
      await bookingRepo.skipActiveStationDev(booking.id); // pos 4 skipped

      await loginToHome(
        tester,
        fixedNow: fixedNow,
        packageRepo: packageRepo,
        bookingRepo: bookingRepo,
        notificationRepo: notificationRepo,
      );

      await tester.tap(find.text('Tracker'));
      await tester.pumpAndSettle();

      expect(find.text('Semua pos telah dilalui'), findsOneWidget);
      expect(find.text('2 selesai · 2 dilewati'), findsOneWidget);
      expect(find.textContaining('4/4'), findsNothing);
      expect(
        find.bySemanticsLabel('2 dari 4 pos selesai, 2 dilewati'),
        findsOneWidget,
      );
      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
    });
  });
}
