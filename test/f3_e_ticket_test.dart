import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mcu_care/core/utils/formatters.dart';
import 'package:mcu_care/core/widgets/status_badge.dart';
import 'package:mcu_care/features/auth/data/mock_auth_repository.dart';
import 'package:mcu_care/features/booking/data/mock_booking_repository.dart';
import 'package:mcu_care/features/booking/models/booking_models.dart';
import 'package:mcu_care/features/booking/presentation/screens/e_ticket_screen.dart';
import 'package:mcu_care/features/booking/utils/fasting_calculator.dart';
import 'package:mcu_care/features/clinic/data/mock_facility_repository.dart';
import 'package:mcu_care/features/home/data/mock_notification_repository.dart';
import 'package:mcu_care/features/home/data/mock_package_repository.dart';
import 'package:mcu_care/main.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUpAll(() async {
    GoogleFonts.config.allowRuntimeFetching = false;
    await initializeDateFormatting('id_ID');
  });

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('StatusBadge centralized status labels', () {
    test('maps every BookingStatus to exact Indonesian label without Terkonfirmasi', () {
      expect(BookingStatus.booked.label, 'Terjadwal');
      expect(BookingStatus.checkedIn.label, 'Sudah Check-in');
      expect(BookingStatus.inProgress.label, 'Sedang Diperiksa');
      expect(BookingStatus.awaitingValidation.label, 'Menunggu Dokter');
      expect(BookingStatus.published.label, 'Hasil Siap');
      expect(BookingStatus.cancelled.label, 'Dibatalkan');
      expect(BookingStatus.noShow.label, 'Tidak Hadir');
      for (final s in BookingStatus.values) {
        expect(s.label.toLowerCase(), isNot(contains('terkonfirmasi')));
      }
      expect(PaymentStatus.pending.label, 'Belum dibayar');
      expect(PaymentStatus.paid.label, 'Lunas');
    });
  });

  group('FastingCalculator', () {
    test('session 08:30 minus 12 hours equals 20:30 the previous day', () {
      final result = FastingCalculator.computeFastingStart(
        date: DateTime(2026, 11, 24),
        sessionLabel: '08:30 – 09:30',
        fastingHours: 12,
      );
      expect(result, DateTime(2026, 11, 23, 20, 30));
      expect(
        AppFormatters.dateFullWithTime(result!),
        'Senin, 23 November 2026, 20:30 WIB',
      );
    });

    test('fastingHours == 0 returns null (no fasting required)', () {
      final result = FastingCalculator.computeFastingStart(
        date: DateTime(2026, 11, 24),
        sessionLabel: '08:30 – 09:30',
        fastingHours: 0,
      );
      expect(result, isNull);
    });
  });

  group('MockBookingRepository cancellation rules', () {
    test('cancelling from booked restores slot quota and stores reason; in_progress is rejected',
        () async {
      final fixedNow = DateTime(2026, 11, 23, 8, 0);
      final packageRepo = MockPackageRepository(simulatedDelay: Duration.zero);
      final bookingRepo = MockBookingRepository(
        simulatedDelay: Duration.zero,
        clock: () => fixedNow,
      );

      final packages = await packageRepo.getPackages(facilityId: 'fac-sentra-01');
      final pkg = packages.first;
      final slotsBefore = await bookingRepo.getAvailableSlots(
        facilityId: 'fac-sentra-01',
      );
      final targetSlot = slotsBefore.firstWhere(
        (s) => s.date.day == 24 && s.sessionLabel == '08:30 – 09:30',
      );
      final initialBookedCount = targetSlot.bookedCount;

      final created = await bookingRepo.createBooking(
        facilityId: 'fac-sentra-01',
        patientId: 'pat-demo-01',
        package: pkg,
        slot: targetSlot,
      );

      // Pastikan kuota berkurang 1 setelah booking
      final slotsAfterBook = await bookingRepo.getAvailableSlots(
        facilityId: 'fac-sentra-01',
      );
      expect(
        slotsAfterBook.firstWhere((s) => s.id == targetSlot.id).bookedCount,
        initialBookedCount + 1,
      );

      // Batalkan dari status booked -> berhasil, kuota kembali, simpan alasan & waktu
      final cancelled = await bookingRepo.cancelBooking(
        bookingId: created.id,
        reason: 'Jadwal bentrok',
      );
      expect(cancelled.status, BookingStatus.cancelled);
      expect(cancelled.cancelReason, 'Jadwal bentrok');
      expect(cancelled.cancelledAt, fixedNow);

      final slotsAfterCancel = await bookingRepo.getAvailableSlots(
        facilityId: 'fac-sentra-01',
      );
      expect(
        slotsAfterCancel.firstWhere((s) => s.id == targetSlot.id).bookedCount,
        initialBookedCount,
      );

      // Buat booking baru, ubah status ke inProgress -> pembatalan HARUS ditolak
      final second = await bookingRepo.createBooking(
        facilityId: 'fac-sentra-01',
        patientId: 'pat-demo-01',
        package: pkg,
        slot: targetSlot,
      );
      await bookingRepo.updateBookingStatusDev(
        second.id,
        BookingStatus.inProgress,
      );

      await expectLater(
        bookingRepo.cancelBooking(bookingId: second.id, reason: 'Sakit'),
        throwsA(isA<BookingCancellationNotAllowedException>()),
      );
    });

    test('cancelCutoffHours > 0 rejects cancellation too close to session start',
        () async {
      // Jadwal sesi: 24 Nov 2026 08:30. Clock saat ini: 24 Nov 2026 07:00 (1,5 jam sebelum sesi)
      var currentTime = DateTime(2026, 11, 23, 8, 0);
      final packageRepo = MockPackageRepository(simulatedDelay: Duration.zero);
      final bookingRepo = MockBookingRepository(
        simulatedDelay: Duration.zero,
        clock: () => currentTime,
        cancelCutoffHours: 2,
      );

      final pkg = (await packageRepo.getPackages(facilityId: 'fac-sentra-01')).first;
      final slots = await bookingRepo.getAvailableSlots(facilityId: 'fac-sentra-01');
      final slot = slots.firstWhere(
        (s) => s.date.day == 24 && s.sessionLabel == '08:30 – 09:30',
      );

      final created = await bookingRepo.createBooking(
        facilityId: 'fac-sentra-01',
        patientId: 'pat-demo-01',
        package: pkg,
        slot: slot,
      );

      // Majukan waktu ke 1,5 jam sebelum sesi (< cutoff 2 jam)
      currentTime = DateTime(2026, 11, 24, 7, 0);

      await expectLater(
        bookingRepo.cancelBooking(bookingId: created.id, reason: 'Sakit'),
        throwsA(
          isA<CancellationTooLateException>().having(
            (e) => e.cutoffHours,
            'cutoffHours',
            2,
          ),
        ),
      );
    });
  });

  group('ETicketScreen widget & accessibility tests', () {
    Future<void> loginToHome(
      WidgetTester tester, {
      required MockPackageRepository packageRepo,
      required MockBookingRepository bookingRepo,
      required MockNotificationRepository notificationRepo,
    }) async {
      await tester.pumpWidget(
        McuCareApp(
          facilityRepository: MockFacilityRepository(simulatedDelay: Duration.zero),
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
        'QR uses strictly qr_token without NIK/name, cancel button only when booked, check-in replaces QR, cancel returns to empty state, meets a11y guidelines',
        (WidgetTester tester) async {
      final fixedNow = DateTime(2026, 11, 23, 8, 0);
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
        packageRepo: packageRepo,
        bookingRepo: bookingRepo,
        notificationRepo: notificationRepo,
      );

      // 1. Buka tab E-Tiket sebelum booking -> EmptyState "Belum ada booking"
      await tester.tap(find.text('E-Tiket'));
      await tester.pumpAndSettle();

      expect(find.text('Belum ada booking'), findsOneWidget);
      expect(find.text('Lihat Paket'), findsOneWidget);
      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));

      // 2. Tap "Lihat Paket" -> kembali ke Beranda & buat booking
      await tester.tap(find.text('Lihat Paket'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('MCU Executive Gold'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Pesan'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('24 Nov'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('08:30 – 09:30'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Konfirmasi Booking'));
      await tester.tap(find.text('Konfirmasi Booking'));
      await tester.pumpAndSettle();

      // 3. Tap "Lihat E-Tiket" -> tampil tiket QR & checklist persiapan
      await tester.tap(find.text('Lihat E-Tiket'));
      await tester.pumpAndSettle();

      final active = await bookingRepo.getActiveBooking(
        facilityId: 'fac-sentra-01',
        patientId: 'pat-contoh-001',
      );
      expect(active, isNotNull);

      // Verifikasi isi QR sama persis dengan qr_token dan TIDAK memuat NIK maupun nama
      expect(find.byType(QrImageView), findsOneWidget);
      final qrBoxFinder = find.byType(TicketQrBox);
      expect(qrBoxFinder, findsOneWidget);
      final qrBox = tester.widget<TicketQrBox>(qrBoxFinder);
      final qrData = qrBox.data;
      expect(qrData, active!.qrToken);
      expect(qrData, isNot(contains('3279011508920004')));
      expect(qrData, isNot(contains('3279')));
      expect(qrData.toLowerCase(), isNot(contains('budi')));
      expect(qrData.toLowerCase(), isNot(contains('pratama')));

      // Label status terpusat "Terjadwal" & pembayaran "Belum dibayar"
      expect(find.text('Terjadwal'), findsOneWidget);
      expect(find.text('Belum dibayar'), findsOneWidget);
      expect(find.text('Tunjukkan QR ini di loket saat check-in.'), findsOneWidget);
      expect(
        find.text('Harap perhatikan hal berikut sebelum hari pemeriksaan.'),
        findsOneWidget,
      );
      expect(
        find.text('Mulai puasa paling lambat: Senin, 23 November 2026, 20:30 WIB'),
        findsOneWidget,
      );

      // Bagian persiapan adalah informasi baca saja: tanpa Checkbox & tanpa penghitung siap
      expect(find.byType(Checkbox), findsNothing);
      expect(find.textContaining('dari 5 siap'), findsNothing);
      expect(
        find.text('Bawa KTP asli untuk verifikasi identitas di loket'),
        findsOneWidget,
      );
      expect(find.text('Batalkan Booking'), findsOneWidget);

      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));

      // 4. Catat pembayaran via repository -> stream memperbarui UI ke "Lunas"
      await bookingRepo.recordPaymentDev(active.id);
      await tester.pumpAndSettle();
      expect(find.text('Lunas'), findsOneWidget);

      // 6. Check-in via repository -> QR hilang, tampil "Anda sudah check-in" + "Lihat Tracker",
      //    dan tombol "Batalkan Booking" tidak lagi tampil
      await bookingRepo.updateBookingStatusDev(active.id, BookingStatus.checkedIn);
      await tester.pumpAndSettle();
      expect(find.byType(QrImageView), findsNothing);
      expect(find.text('Sudah Check-in'), findsOneWidget);
      expect(find.text('Anda sudah check-in'), findsOneWidget);
      expect(find.text('Lihat Tracker'), findsOneWidget);
      expect(find.text('Batalkan Booking'), findsNothing);

      // 7. Kembalikan ke booked & uji pembatalan lewat bottom sheet
      await bookingRepo.updateBookingStatusDev(active.id, BookingStatus.booked);
      await tester.pumpAndSettle();
      expect(find.text('Batalkan Booking'), findsOneWidget);

      await tester.ensureVisible(find.text('Batalkan Booking'));
      await tester.tap(find.text('Batalkan Booking'));
      await tester.pumpAndSettle();

      expect(find.text('Batalkan booking?'), findsOneWidget);
      await tester.tap(find.text('Jadwal bentrok'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Ya, Batalkan'));
      await tester.tap(find.text('Ya, Batalkan'));
      await tester.pumpAndSettle();

      expect(find.text('Booking dibatalkan'), findsOneWidget);
      expect(find.text('Belum ada booking'), findsOneWidget);

      // 8. Beranda tidak lagi menampilkan kartu Booking Aktif
      await tester.tap(find.text('Beranda'));
      await tester.pumpAndSettle();
      expect(find.text('Booking Aktif'), findsNothing);
    });
  });
}
