import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mcu_care/core/utils/formatters.dart';
import 'package:mcu_care/core/widgets/app_chip.dart';
import 'package:mcu_care/features/auth/data/mock_auth_repository.dart';
import 'package:mcu_care/features/booking/data/mock_booking_repository.dart';
import 'package:mcu_care/features/clinic/data/mock_facility_repository.dart';
import 'package:mcu_care/features/home/data/mock_notification_repository.dart';
import 'package:mcu_care/features/home/data/mock_package_repository.dart';
import 'package:mcu_care/main.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUpAll(() async {
    GoogleFonts.config.allowRuntimeFetching = false;
    await initializeDateFormatting('id_ID');
  });

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('AppFormatters locale id_ID', () {
    test('24 November 2026 formats weekday as "Sel" (Selasa)', () {
      final date = DateTime(2026, 11, 24);
      expect(AppFormatters.dayShort(date), 'Sel');
      expect(AppFormatters.dateDayMonth(date), '24 Nov');
      expect(AppFormatters.dateFull(date), 'Selasa, 24 November 2026');
    });
  });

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
      'Tahap F2b: Full booking flow, disabled confirmation before selection, full slot disabled, active booking card & duplicate block',
      (WidgetTester tester) async {
    final fixedNow = DateTime(2026, 11, 23, 8, 0); // Senin, 23 Nov 2026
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

    // 1. Beranda tampil & sapaan "Halo, Budi" benar
    expect(find.text('Halo, Budi', findRichText: true), findsOneWidget);
    expect(find.text('MCU Executive Gold'), findsOneWidget);

    // 2. Buka kategori Executive -> Daftar Paket (/packages?category=executive)
    await tester.tap(find.text('Executive'));
    await tester.pumpAndSettle();
    expect(find.text('Paket Executive'), findsOneWidget);
    expect(find.text('MCU Executive Gold'), findsOneWidget);
    await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
    await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));

    // 3. Buka Detail Paket (/packages/pkg-exec-gold)
    await tester.tap(find.text('MCU Executive Gold'));
    await tester.pumpAndSettle();
    expect(find.text('Detail Paket'), findsOneWidget);
    expect(find.text('Tentang Paket'), findsOneWidget);
    expect(find.text('Isi Pemeriksaan'), findsOneWidget);
    expect(find.text('Pesan'), findsOneWidget);
    await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
    await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));

    // 4. Tap Pesan -> layar Booking (/booking/pkg-exec-gold)
    await tester.tap(find.text('Pesan'));
    await tester.pumpAndSettle();
    expect(find.text('Pilih Jadwal'), findsOneWidget);
    expect(find.text('Pembayaran dilakukan di klinik'), findsOneWidget);

    // Baris terpisah untuk Tanggal dan Sesi
    expect(find.text('Tanggal'), findsNWidgets(2)); // section header + summary row
    expect(find.text('Sesi'), findsOneWidget);

    // Tombol Konfirmasi Booking nonaktif sebelum tanggal & sesi dipilih
    ElevatedButton confirmButton() => tester.widget<ElevatedButton>(
          find.widgetWithText(ElevatedButton, 'Konfirmasi Booking'),
        );
    expect(confirmButton().onPressed, isNull);

    // 5. Pilih tanggal 24 Nov (Selasa -> "Sel" dihitung dari DateTime via intl id_ID)
    final tuesdayChip = find.ancestor(
      of: find.text('24 Nov'),
      matching: find.byType(AppChip),
    );
    expect(tuesdayChip, findsOneWidget);
    expect(
      find.descendant(of: tuesdayChip, matching: find.text('Sel')),
      findsOneWidget,
    );
    await tester.tap(tuesdayChip);
    await tester.pumpAndSettle();

    // Setelah pilih tanggal saja (belum pilih sesi), tombol masih nonaktif
    expect(confirmButton().onPressed, isNull);

    // 6. Slot penuh ("Penuh") tampil nonaktif & mengetuknya tidak mengaktifkan tombol
    final fullSlotChip = find.ancestor(
      of: find.text('Penuh'),
      matching: find.byType(AppChip),
    );
    expect(fullSlotChip, findsAtLeastNWidgets(1));
    final fullChipWidget = tester.widget<AppChip>(fullSlotChip.first);
    expect(fullChipWidget.enabled, isFalse);

    await tester.tap(fullSlotChip.first);
    await tester.pumpAndSettle();
    expect(confirmButton().onPressed, isNull);

    // 7. Pilih sesi tersedia (08:30 – 09:30) -> tombol Konfirmasi Booking aktif
    await tester.tap(find.text('08:30 – 09:30'));
    await tester.pumpAndSettle();
    expect(confirmButton().onPressed, isNotNull);

    await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
    await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));

    // 8. Konfirmasi Booking -> layar Booking Berhasil
    await tester.ensureVisible(find.text('Konfirmasi Booking'));
    await tester.tap(find.text('Konfirmasi Booking'));
    await tester.pumpAndSettle();

    expect(find.text('Booking Berhasil'), findsOneWidget);
    expect(find.text('Bayar di klinik saat check-in'), findsOneWidget);
    expect(find.text('Selasa, 24 November 2026'), findsOneWidget);
    expect(find.text('08:30 – 09:30'), findsOneWidget);
    await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
    await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));

    // 9. Kembali ke Beranda -> kartu Booking Aktif tampil
    await tester.ensureVisible(find.text('Kembali ke Beranda'));
    await tester.tap(find.text('Kembali ke Beranda'));
    await tester.pumpAndSettle();

    expect(find.text('Booking Aktif'), findsOneWidget);
    expect(find.text('Lihat E-Tiket'), findsOneWidget);

    // 10. Coba pesan paket lagi -> ditolak karena masih ada booking aktif
    await tester.ensureVisible(find.text('MCU Basic Sehat'));
    await tester.tap(find.text('MCU Basic Sehat'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Pesan'));
    await tester.pumpAndSettle();

    expect(find.text('Anda masih memiliki booking aktif'), findsOneWidget);
    expect(find.text('Konfirmasi Booking'), findsNothing);
  });

  testWidgets(
      'Booking handles SlotFullException by showing snackbar and clearing session selection',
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

    await tester.tap(find.text('MCU Executive Gold'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Pesan'));
    await tester.pumpAndSettle();

    // Pilih tanggal 24 Nov dan sesi 08:30 – 09:30
    await tester.tap(find.text('24 Nov'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('08:30 – 09:30'));
    await tester.pumpAndSettle();

    // Simulasikan slot baru saja penuh sebelum user menekan Konfirmasi
    final slots = await bookingRepo.getAvailableSlots(
      facilityId: 'fac-sentra-01',
      days: 14,
    );
    final targetSlot = slots.firstWhere(
      (s) => s.date.day == 24 && s.sessionLabel == '08:30 – 09:30',
    );
    bookingRepo.forceMarkSlotFull(targetSlot.id);

    await tester.ensureVisible(find.text('Konfirmasi Booking'));
    await tester.tap(find.text('Konfirmasi Booking'));
    await tester.pumpAndSettle();

    expect(find.text('Sesi baru saja penuh, pilih sesi lain'), findsOneWidget);
    final confirmBtn = tester.widget<ElevatedButton>(
      find.widgetWithText(ElevatedButton, 'Konfirmasi Booking'),
    );
    expect(confirmBtn.onPressed, isNull);
  });

  testWidgets('Notifications screen lists items and meets accessibility guidelines',
      (WidgetTester tester) async {
    final packageRepo = MockPackageRepository(simulatedDelay: Duration.zero);
    final bookingRepo = MockBookingRepository(simulatedDelay: Duration.zero);
    final notificationRepo = MockNotificationRepository(
      simulatedDelay: Duration.zero,
    );

    await loginToHome(
      tester,
      packageRepo: packageRepo,
      bookingRepo: bookingRepo,
      notificationRepo: notificationRepo,
    );

    await tester.tap(find.byTooltip('Notifikasi'));
    await tester.pumpAndSettle();

    expect(find.text('Notifikasi'), findsOneWidget);
    expect(find.text('Selamat Datang di MCU-Care'), findsOneWidget);
    await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
    await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
  });
}
