import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mcu_care/core/theme/app_theme.dart';
import 'package:mcu_care/core/utils/formatters.dart';
import 'package:mcu_care/core/widgets/booking_code_chip.dart';
import 'package:mcu_care/features/auth/data/mock_auth_repository.dart';
import 'package:mcu_care/features/booking/data/mock_booking_repository.dart';
import 'package:mcu_care/features/booking/models/booking_models.dart';
import 'package:mcu_care/features/booking/presentation/screens/e_ticket_screen.dart';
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

  group('Koreksi A: Non-monospace typography, formatNikMasked & BookingCodeChip',
      () {
    test('formatNikMasked formats "3279********0004" to "3279 •••• •••• 0004"',
        () {
      expect(formatNikMasked('3279********0004'), '3279 •••• •••• 0004');
      expect(formatNikMasked('3279011508920004'), '3279 •••• •••• 0004');
    });

    test('no monospace TextStyle or monospace font family remains in lib/', () {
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

    testWidgets(
        'BookingCodeChip uses non-monospace tabular style, copies code with snackbar, and meets a11y guidelines',
        (WidgetTester tester) async {
      String? copiedText;
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        (MethodCall call) async {
          if (call.method == 'Clipboard.setData') {
            final args = call.arguments as Map<dynamic, dynamic>;
            copiedText = args['text'] as String?;
          }
          return null;
        },
      );
      addTearDown(() {
        tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          SystemChannels.platform,
          null,
        );
      });

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: const Scaffold(
            body: Center(
              child: BookingCodeChip(code: 'MCU-261124-001'),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final textWidget = tester.widget<Text>(find.text('MCU-261124-001'));
      final style = textWidget.style!;
      expect(style.fontSize, 14);
      expect(style.fontWeight, FontWeight.w600);
      expect(style.letterSpacing, 0.4);
      expect(style.fontFamily?.toLowerCase() ?? '', isNot(contains('mono')));
      expect(style.fontFeatures, contains(const FontFeature.tabularFigures()));

      expect(
        find.bySemanticsLabel('Kode booking MCU-261124-001, ketuk untuk menyalin'),
        findsOneWidget,
      );
      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));

      await tester.tap(find.byType(BookingCodeChip));
      await tester.pumpAndSettle();

      expect(copiedText, 'MCU-261124-001');
      expect(find.text('Kode disalin'), findsOneWidget);
    });
  });

  group('Koreksi B: ETicketScreen status card consistency per BookingStatus', () {
    Future<void> pumpETicketWithStatus(
      WidgetTester tester,
      BookingStatus status,
    ) async {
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
      if (status != BookingStatus.booked) {
        await bookingRepo.updateBookingStatusDev(booking.id, status);
      }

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

      await tester.tap(find.text('E-Tiket'));
      await tester.pumpAndSettle();
    }

    testWidgets('E-Tiket status booked shows QR, Terjadwal badge, BookingCodeChip, formatted NIK, and Batalkan Booking',
        (WidgetTester tester) async {
      await pumpETicketWithStatus(tester, BookingStatus.booked);

      expect(find.text('Terjadwal'), findsOneWidget);
      expect(find.byType(QrImageView), findsOneWidget);
      expect(find.byType(TicketQrBox), findsOneWidget);
      expect(find.byType(BookingCodeChip), findsOneWidget);
      expect(find.text('3279 •••• •••• 0004'), findsOneWidget);
      expect(find.text('Batalkan Booking'), findsOneWidget);
    });

    testWidgets('E-Tiket status checked_in shows "Anda sudah check-in", Lihat Tracker, Sudah Check-in badge, no QR/cancel',
        (WidgetTester tester) async {
      await pumpETicketWithStatus(tester, BookingStatus.checkedIn);

      expect(find.text('Sudah Check-in'), findsOneWidget);
      expect(find.text('Anda sudah check-in'), findsOneWidget);
      expect(find.text('Lihat Tracker'), findsOneWidget);
      expect(find.byType(QrImageView), findsNothing);
      expect(find.text('Batalkan Booking'), findsNothing);
    });

    testWidgets('E-Tiket status in_progress shows "Pemeriksaan sedang berlangsung", Lihat Tracker, Sedang Diperiksa badge, no QR/cancel',
        (WidgetTester tester) async {
      await pumpETicketWithStatus(tester, BookingStatus.inProgress);

      expect(find.text('Sedang Diperiksa'), findsOneWidget);
      expect(find.text('Pemeriksaan sedang berlangsung'), findsOneWidget);
      expect(find.text('Lihat Tracker'), findsOneWidget);
      expect(find.byType(QrImageView), findsNothing);
      expect(find.text('Batalkan Booking'), findsNothing);
    });

    testWidgets('E-Tiket status awaiting_validation shows "Pemeriksaan selesai", "Menunggu validasi dokter", Lihat Tracker, Menunggu Dokter badge, no QR/cancel',
        (WidgetTester tester) async {
      await pumpETicketWithStatus(tester, BookingStatus.awaitingValidation);

      expect(find.text('Menunggu Dokter'), findsOneWidget);
      expect(find.text('Pemeriksaan selesai'), findsOneWidget);
      expect(find.text('Menunggu validasi dokter'), findsOneWidget);
      expect(find.text('Lihat Tracker'), findsOneWidget);
      expect(find.byType(QrImageView), findsNothing);
      expect(find.text('Batalkan Booking'), findsNothing);
    });

    testWidgets('E-Tiket status published shows "Hasil sudah siap", Lihat Hasil, Hasil Siap badge, no check-in/station text, no QR/cancel',
        (WidgetTester tester) async {
      await pumpETicketWithStatus(tester, BookingStatus.published);

      expect(find.text('Hasil Siap'), findsOneWidget);
      expect(find.text('Hasil sudah siap'), findsOneWidget);
      expect(find.text('Lihat Hasil'), findsOneWidget);
      expect(find.textContaining('check-in'), findsNothing);
      expect(find.textContaining('urutan pos'), findsNothing);
      expect(find.byType(QrImageView), findsNothing);
      expect(find.text('Batalkan Booking'), findsNothing);
    });
  });
}
