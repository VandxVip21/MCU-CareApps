import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mcu_care/core/config/app_config.dart';
import 'package:mcu_care/core/router/app_router.dart';
import 'package:mcu_care/features/auth/data/mock_auth_repository.dart';
import 'package:mcu_care/features/booking/data/mock_booking_repository.dart';
import 'package:mcu_care/features/booking/providers/booking_provider.dart';
import 'package:mcu_care/features/clinic/data/mock_facility_repository.dart';
import 'package:mcu_care/features/home/data/mock_notification_repository.dart';
import 'package:mcu_care/features/home/data/mock_package_repository.dart';
import 'package:mcu_care/features/results/data/mock_result_repository.dart';
import 'package:mcu_care/main.dart';
import 'package:shared_preferences/shared_preferences.dart';

Widget _buildW1bTestApp({
  Key? key,
  required bool demoMode,
  String? initialLocation,
}) {
  final bookingRepo = MockBookingRepository(simulatedDelay: Duration.zero);
  return McuCareApp(
    key: key,
    demoMode: demoMode,
    initialLocation: initialLocation,
    facilityRepository: MockFacilityRepository(simulatedDelay: Duration.zero),
    authRepository: MockAuthRepository(simulatedDelay: Duration.zero),
    packageRepository: MockPackageRepository(simulatedDelay: Duration.zero),
    bookingRepository: bookingRepo,
    notificationRepository: MockNotificationRepository(
      simulatedDelay: Duration.zero,
    ),
    resultRepository: MockResultRepository(
      bookingRepository: bookingRepo,
      simulatedDelay: Duration.zero,
    ),
  );
}

Future<void> _loginWithSeededClinic(WidgetTester tester) async {
  final fields = find.byType(TextFormField);
  await tester.enterText(fields.at(0), '3279011508920004');
  await tester.enterText(fields.at(1), '246810');
  await tester.ensureVisible(find.byType(ElevatedButton));
  await tester.tap(find.byType(ElevatedButton));
  await tester.pumpAndSettle();
}

void main() {
  setUpAll(() async {
    GoogleFonts.config.allowRuntimeFetching = false;
    await initializeDateFormatting('id_ID');
  });

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('Keamanan parameter ?redirect=', () {
    test('rejects external URLs, double-slash, backslash, JS URI, control chars',
        () {
      expect(
        AppRouter.sanitizeRedirectTarget('https://evil.example'),
        isNull,
      );
      expect(
        AppRouter.sanitizeRedirectTarget('//evil.example'),
        isNull,
      );
      expect(
        AppRouter.sanitizeRedirectTarget(r'/\evil.example'),
        isNull,
      );
      expect(
        AppRouter.sanitizeRedirectTarget('/%5cevil.example'),
        isNull,
      );
      expect(
        AppRouter.sanitizeRedirectTarget('javascript:alert(1)'),
        isNull,
      );
      expect(
        AppRouter.sanitizeRedirectTarget('/results/abc\n'),
        isNull,
      );
      expect(
        AppRouter.sanitizeRedirectTarget('/results/\x00abc'),
        isNull,
      );
      expect(
        AppRouter.sanitizeRedirectTarget('/results/abc'),
        '/results/abc',
      );
    });

    testWidgets('unsafe redirect query falls back to /home after login',
        (tester) async {
      SharedPreferences.setMockInitialValues({
        'mcu_care_active_facility_join_code': 'SENTRA01',
      });

      await tester.pumpWidget(
        _buildW1bTestApp(
          demoMode: false,
          initialLocation: '/login?redirect=https://evil.example',
        ),
      );
      await tester.pumpAndSettle();

      await _loginWithSeededClinic(tester);
      expect(find.text('Halo, Budi', findRichText: true), findsOneWidget);
    });
  });

  group('Mode Demo (DEMO_MODE)', () {
    test('AppConfig.isDemoMode defaults to false', () {
      expect(AppConfig.isDemoMode, isFalse);
    });

    testWidgets(
        'when demoMode = true: shows MODE DEMO in Login & Profil, opens /demo-tools, reset clears viewed-result marker',
        (tester) async {
      SharedPreferences.setMockInitialValues({
        'mcu_care_active_facility_join_code': 'SENTRA01',
        BookingProvider.viewedResultIdsStorageKey: ['bkg-hist-2026-01'],
      });

      await tester.pumpWidget(
        _buildW1bTestApp(
          demoMode: true,
          initialLocation: '/login',
        ),
      );
      await tester.pumpAndSettle();

      // Label kecil MODE DEMO terlihat di layar Masuk
      expect(find.text('MODE DEMO'), findsOneWidget);

      await _loginWithSeededClinic(tester);

      // Buka Profil -> label MODE DEMO & baris Panel Demo terlihat
      await tester.tap(find.text('BP'));
      await tester.pumpAndSettle();

      expect(find.text('MODE DEMO'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Panel Demo'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Panel Demo'), findsOneWidget);

      // Buka Panel Demo (/demo-tools) -> semua kontrol loket/pos/reset ada
      await tester.tap(find.text('Panel Demo'));
      await tester.pumpAndSettle();

      expect(find.text('Panel Demo'), findsOneWidget);
      expect(find.text('MODE DEMO'), findsOneWidget);
      expect(find.text('Catat pembayaran (loket)'), findsOneWidget);
      expect(find.text('Check-in booking aktif'), findsOneWidget);
      expect(find.text('Mulai pos aktif'), findsOneWidget);
      expect(find.text('Selesaikan pos aktif'), findsOneWidget);
      expect(find.text('Lewati pos aktif'), findsOneWidget);
      expect(find.text('Validasi dokter'), findsOneWidget);

      // Reset data tiruan membersihkan penanda lokal hasil sudah dibuka
      await tester.scrollUntilVisible(
        find.text('Reset data tiruan'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.tap(find.text('Reset data tiruan'));
      await tester.pumpAndSettle();

      final prefs = await SharedPreferences.getInstance();
      expect(
        prefs.getStringList(BookingProvider.viewedResultIdsStorageKey),
        isNull,
      );
    });

    testWidgets(
        'when demoMode = false: hides MODE DEMO & Panel Demo, and /demo-tools is unregistered (404)',
        (tester) async {
      SharedPreferences.setMockInitialValues({
        'mcu_care_active_facility_join_code': 'SENTRA01',
      });

      await tester.pumpWidget(
        _buildW1bTestApp(
          demoMode: false,
          initialLocation: '/login',
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('MODE DEMO'), findsNothing);

      await _loginWithSeededClinic(tester);

      await tester.tap(find.text('BP'));
      await tester.pumpAndSettle();

      expect(find.text('MODE DEMO'), findsNothing);
      expect(find.text('Panel Demo'), findsNothing);

      // Akses langsung /demo-tools pada build tanpa DEMO_MODE (sesi sudah masuk) -> 404
      await tester.pumpWidget(
        _buildW1bTestApp(
          key: const ValueKey('app-demo-404'),
          demoMode: false,
          initialLocation: '/demo-tools',
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Halaman Tidak Ditemukan'), findsOneWidget);
    });
  });
}
