import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mcu_care/core/widgets/initials_avatar.dart';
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

  testWidgets(
      'Select Clinic -> Login -> Beranda -> Profil & Keluar -> Cold restart does not auto-login',
      (WidgetTester tester) async {
    await tester.pumpWidget(
      McuCareApp(
        key: const ValueKey('app-session-1'),
        facilityRepository: MockFacilityRepository(simulatedDelay: Duration.zero),
        authRepository: MockAuthRepository(simulatedDelay: Duration.zero),
        packageRepository: MockPackageRepository(simulatedDelay: Duration.zero),
        bookingRepository: MockBookingRepository(simulatedDelay: Duration.zero),
        notificationRepository: MockNotificationRepository(
          simulatedDelay: Duration.zero,
        ),
      ),
    );
    await tester.pumpAndSettle();

    // 1. Pilih Klinik
    expect(find.text('Pilih Klinik'), findsOneWidget);
    await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
    await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));

    await tester.enterText(find.byType(TextFormField).first, 'SENTRA01');
    await tester.tap(find.text('Lanjutkan'));
    await tester.pumpAndSettle();

    // 2. Masuk dengan NIK & PIN
    expect(find.text('MCU-CARE CLINIC'), findsOneWidget);
    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), '3279011508920004');
    await tester.enterText(fields.at(1), '246810');
    await tester.ensureVisible(find.byType(ElevatedButton));
    await tester.tap(find.byType(ElevatedButton));
    await tester.pumpAndSettle();

    // 3. Beranda nyata tampil (sapaan tanpa spasi sebelum koma + katalog)
    expect(find.text('Halo, Budi', findRichText: true), findsOneWidget);
    expect(find.text('Kategori'), findsOneWidget);
    expect(find.text('Paket Populer'), findsOneWidget);
    expect(find.text('MCU Executive Gold'), findsOneWidget);

    // Shell 4 tab tetap ada
    expect(find.text('Beranda'), findsOneWidget);
    expect(find.text('E-Tiket'), findsOneWidget);
    expect(find.text('Tracker'), findsOneWidget);
    expect(find.text('Hasil'), findsOneWidget);

    await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
    await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));

    // 4. Buka layar Profil (/profile) lewat avatar inisial -> cek info & tap Keluar
    await tester.tap(find.byType(InitialsAvatar));
    await tester.pumpAndSettle();

    expect(find.text('Profil'), findsOneWidget);
    expect(find.text('RS Sentra Medika Nusantara'), findsOneWidget);
    expect(find.text('3279 •••• •••• 0004'), findsOneWidget);
    expect(find.text('+62 812 •••• 7890'), findsOneWidget);

    await tester.ensureVisible(find.text('Keluar'));
    await tester.tap(find.text('Keluar'));
    await tester.pumpAndSettle();

    // Konfirmasi pada bottom sheet Keluar
    expect(find.text('Keluar dari Akun?'), findsOneWidget);
    await tester.tap(find.widgetWithText(ElevatedButton, 'Keluar'));
    await tester.pumpAndSettle();

    expect(find.text('Lupa PIN?'), findsOneWidget);

    // 5. Simulasi tutup & buka ulang aplikasi setelah Keluar -> tidak masuk otomatis
    await tester.pumpWidget(
      McuCareApp(
        key: const ValueKey('app-session-2'),
        facilityRepository: MockFacilityRepository(simulatedDelay: Duration.zero),
        authRepository: MockAuthRepository(simulatedDelay: Duration.zero),
        packageRepository: MockPackageRepository(simulatedDelay: Duration.zero),
        bookingRepository: MockBookingRepository(simulatedDelay: Duration.zero),
        notificationRepository: MockNotificationRepository(
          simulatedDelay: Duration.zero,
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('MCU-CARE CLINIC'), findsOneWidget);
    expect(find.text('Lupa PIN?'), findsOneWidget);
  });
}
