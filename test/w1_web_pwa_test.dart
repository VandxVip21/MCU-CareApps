import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mcu_care/core/router/app_router.dart';
import 'package:mcu_care/core/router/app_routes.dart';
import 'package:mcu_care/core/widgets/responsive_mobile_frame.dart';
import 'package:mcu_care/features/auth/data/mock_auth_repository.dart';
import 'package:mcu_care/features/booking/data/mock_booking_repository.dart';
import 'package:mcu_care/features/clinic/data/mock_facility_repository.dart';
import 'package:mcu_care/features/home/data/mock_notification_repository.dart';
import 'package:mcu_care/features/home/data/mock_package_repository.dart';
import 'package:mcu_care/features/pwa/utils/ios_install_detector_rules.dart';
import 'package:mcu_care/features/pwa/widgets/ios_install_prompt_sheet.dart';
import 'package:mcu_care/features/results/data/mock_result_repository.dart';
import 'package:mcu_care/main.dart';
import 'package:shared_preferences/shared_preferences.dart';

Widget _buildTestApp({
  String? initialLocation,
  MockBookingRepository? bookingRepository,
}) {
  final bookingRepo =
      bookingRepository ?? MockBookingRepository(simulatedDelay: Duration.zero);
  return McuCareApp(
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

void main() {
  setUpAll(() async {
    GoogleFonts.config.allowRuntimeFetching = false;
    await initializeDateFormatting('id_ID');
  });

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    IosInstallPromptSheet.resetTestState();
  });

  tearDown(() {
    IosInstallPromptSheet.resetTestState();
  });

  group('iOS Safari PWA detector rules', () {
    test('detects Safari on iPhone when not standalone', () {
      const iphoneSafariUa =
          'Mozilla/5.0 (iPhone; CPU iPhone OS 17_4 like Mac OS X) '
          'AppleWebKit/605.1.15 (KHTML, like Gecko) Version/17.4 '
          'Mobile/15E148 Safari/604.1';
      expect(
        isIosSafariBrowser(
          userAgent: iphoneSafariUa,
          maxTouchPoints: 5,
          isStandalone: false,
        ),
        isTrue,
      );
      expect(
        isIosSafariBrowser(
          userAgent: iphoneSafariUa,
          maxTouchPoints: 5,
          isStandalone: true,
        ),
        isFalse,
      );
    });

    test('detects iPadOS desktop-mode Safari and rejects non-Safari/Android',
        () {
      const ipadDesktopUa =
          'Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) '
          'AppleWebKit/605.1.15 (KHTML, like Gecko) Version/17.4 Safari/605.1.15';
      const iosChromeUa =
          'Mozilla/5.0 (iPhone; CPU iPhone OS 17_4 like Mac OS X) '
          'AppleWebKit/605.1.15 (KHTML, like Gecko) CriOS/123.0.6312.52 '
          'Mobile/15E148 Safari/604.1';
      const androidChromeUa =
          'Mozilla/5.0 (Linux; Android 14; Pixel 8) AppleWebKit/537.36 '
          '(KHTML, like Gecko) Chrome/123.0.0.0 Mobile Safari/537.36';

      expect(
        isIosSafariBrowser(
          userAgent: ipadDesktopUa,
          maxTouchPoints: 5,
          isStandalone: false,
        ),
        isTrue,
      );
      expect(
        isIosSafariBrowser(
          userAgent: ipadDesktopUa,
          maxTouchPoints: 0,
          isStandalone: false,
        ),
        isFalse,
      );
      expect(
        isIosSafariBrowser(
          userAgent: iosChromeUa,
          maxTouchPoints: 5,
          isStandalone: false,
        ),
        isFalse,
      );
      expect(
        isIosSafariBrowser(
          userAgent: androidChromeUa,
          maxTouchPoints: 5,
          isStandalone: false,
        ),
        isFalse,
      );
    });
  });

  group('ResponsiveMobileFrame', () {
    testWidgets('centers content at max 480 px when viewport width > 600 px',
        (tester) async {
      tester.view.physicalSize = const Size(1280, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      Size? innerMediaSize;
      await tester.pumpWidget(
        MaterialApp(
          builder: (context, child) => ResponsiveMobileFrame(
            child: child ?? const SizedBox.shrink(),
          ),
          home: Builder(
            builder: (context) {
              innerMediaSize = MediaQuery.sizeOf(context);
              return const SizedBox.expand();
            },
          ),
        ),
      );

      expect(innerMediaSize?.width, 480);
      expect(innerMediaSize?.height, 800);
      expect(find.byType(ColoredBox), findsWidgets);
    });

    testWidgets('uses full width when viewport width <= 600 px',
        (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      Size? innerMediaSize;
      await tester.pumpWidget(
        MaterialApp(
          builder: (context, child) => ResponsiveMobileFrame(
            child: child ?? const SizedBox.shrink(),
          ),
          home: Builder(
            builder: (context) {
              innerMediaSize = MediaQuery.sizeOf(context);
              return const SizedBox.expand();
            },
          ),
        ),
      );

      expect(innerMediaSize?.width, 390);
      expect(innerMediaSize?.height, 844);
    });
  });

  group('Clinic link /k/:code & deep link redirects', () {
    test('computeRedirect handles root / cleanly in all states', () {
      expect(
        AppRouter.computeRedirect(
          location: AppRoutes.root,
          isInitialized: false,
          hasFacility: false,
          isAuthenticated: false,
        ),
        AppRoutes.splash,
      );
      expect(
        AppRouter.computeRedirect(
          location: AppRoutes.root,
          isInitialized: true,
          hasFacility: false,
          isAuthenticated: false,
        ),
        AppRoutes.selectClinic,
      );
      expect(
        AppRouter.computeRedirect(
          location: AppRoutes.root,
          isInitialized: true,
          hasFacility: true,
          isAuthenticated: false,
        ),
        AppRoutes.login,
      );
      expect(
        AppRouter.computeRedirect(
          location: AppRoutes.root,
          isInitialized: true,
          hasFacility: true,
          isAuthenticated: true,
        ),
        AppRoutes.home,
      );
    });

    testWidgets('/k/SENTRA01 selects clinic automatically and navigates to Login',
        (tester) async {
      await tester.pumpWidget(
        _buildTestApp(initialLocation: '/k/SENTRA01'),
      );
      await tester.pumpAndSettle();

      expect(find.text('MCU-CARE CLINIC'), findsOneWidget);
      expect(find.text('Masuk'), findsWidgets);
    });

    testWidgets(
        '/k/SALAH redirects to Select Clinic with Kode klinik tidak ditemukan error',
        (tester) async {
      await tester.pumpWidget(
        _buildTestApp(initialLocation: '/k/SALAH'),
      );
      await tester.pumpAndSettle();

      expect(find.text('Pilih Klinik'), findsOneWidget);
      expect(find.text('Kode klinik tidak ditemukan.'), findsOneWidget);
    });

    testWidgets(
        '/k/NONAKTIF redirects to Select Clinic with inactive clinic error',
        (tester) async {
      await tester.pumpWidget(
        _buildTestApp(initialLocation: '/k/NONAKTIF'),
      );
      await tester.pumpAndSettle();

      expect(find.text('Pilih Klinik'), findsOneWidget);
      expect(
        find.text('Klinik sedang nonaktif. Hubungi loket klinik Anda.'),
        findsOneWidget,
      );
    });

    testWidgets(
        'deep link /results/bkg-hist-2026-01 redirects to Login then returns after login',
        (tester) async {
      SharedPreferences.setMockInitialValues({
        'mcu_care_active_facility_join_code': 'SENTRA01',
      });

      await tester.pumpWidget(
        _buildTestApp(initialLocation: '/results/bkg-hist-2026-01'),
      );
      await tester.pumpAndSettle();

      // Harus diarahkan ke halaman Masuk lebih dulu
      expect(find.text('MCU-CARE CLINIC'), findsOneWidget);
      final fields = find.byType(TextFormField);
      await tester.enterText(fields.at(0), '3279011508920004');
      await tester.enterText(fields.at(1), '246810');
      await tester.ensureVisible(find.byType(ElevatedButton));
      await tester.tap(find.byType(ElevatedButton));
      await tester.pumpAndSettle();

      // Setelah masuk, langsung kembali ke Detail Hasil yang dituju
      expect(find.text('Detail Hasil'), findsOneWidget);
      expect(find.text('Unduh / Bagikan PDF'), findsOneWidget);
    });

    testWidgets('unknown route renders friendly 404 screen', (tester) async {
      SharedPreferences.setMockInitialValues({
        'mcu_care_active_facility_join_code': 'SENTRA01',
      });

      await tester.pumpWidget(
        _buildTestApp(initialLocation: '/halaman-tidak-ada'),
      );
      await tester.pumpAndSettle();

      // Masuk terlebih dahulu agar menuju rute yang diminta -> 404 ramah
      final fields = find.byType(TextFormField);
      await tester.enterText(fields.at(0), '3279011508920004');
      await tester.enterText(fields.at(1), '246810');
      await tester.ensureVisible(find.byType(ElevatedButton));
      await tester.tap(find.byType(ElevatedButton));
      await tester.pumpAndSettle();

      expect(find.text('Halaman Tidak Ditemukan'), findsOneWidget);
      expect(find.text('Kembali ke Beranda'), findsOneWidget);
    });
  });

  group('iOS install prompt sheet', () {
    testWidgets('shows once before login when eligible and meets tap target a11y',
        (tester) async {
      IosInstallPromptSheet.eligibilityCheckerOverride = () => true;

      await tester.pumpWidget(
        _buildTestApp(initialLocation: AppRoutes.selectClinic),
      );
      await tester.pumpAndSettle();

      expect(find.text('Pasang MCU-Care di iPhone'), findsOneWidget);
      expect(
        find.text('Pasang sebelum masuk agar tidak perlu masuk dua kali.'),
        findsOneWidget,
      );
      expect(
        find.text('2. Pilih "Tambahkan ke Layar Utama".'),
        findsOneWidget,
      );

      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));

      await tester.tap(find.text('Mengerti'));
      await tester.pumpAndSettle();
      expect(find.text('Pasang MCU-Care di iPhone'), findsNothing);

      // Buka layar Masuk — tidak boleh muncul lagi karena sudah tersimpan di SharedPreferences
      await tester.enterText(find.byType(TextFormField).first, 'SENTRA01');
      await tester.tap(find.text('Lanjutkan'));
      await tester.pumpAndSettle();
      expect(find.text('Pasang MCU-Care di iPhone'), findsNothing);
    });

    testWidgets('does not show on non-iOS/Android browsers', (tester) async {
      IosInstallPromptSheet.eligibilityCheckerOverride = () => false;

      await tester.pumpWidget(
        _buildTestApp(initialLocation: AppRoutes.selectClinic),
      );
      await tester.pumpAndSettle();

      expect(find.text('Pasang MCU-Care di iPhone'), findsNothing);
    });
  });
}
