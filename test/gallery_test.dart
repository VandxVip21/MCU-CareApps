import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:mcu_care/core/router/app_routes.dart';
import 'package:mcu_care/features/auth/data/mock_auth_repository.dart';
import 'package:mcu_care/features/clinic/data/mock_facility_repository.dart';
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

  testWidgets('/dev/gallery renders components & all 3 screen previews cleanly',
      (WidgetTester tester) async {
    await tester.pumpWidget(
      McuCareApp(
        initialLocation: AppRoutes.devGallery,
        facilityRepository: MockFacilityRepository(simulatedDelay: Duration.zero),
        authRepository: MockAuthRepository(simulatedDelay: Duration.zero),
      ),
    );
    // Tab 0 menampilkan CircularProgressIndicator pada AppButton loading showcase.
    await tester.pump(const Duration(milliseconds: 300));

    // Tab 0: Komponen
    expect(find.text('Galeri Komponen (Debug)'), findsOneWidget);
    expect(find.text('AppButton (Primary & Outline)'), findsOneWidget);

    // Tab 1: Preview Home
    await tester.tap(find.text('Preview Home'));
    await tester.pumpAndSettle();
    expect(find.text('Kategori'), findsOneWidget);
    expect(find.text('Basic'), findsOneWidget);
    expect(find.text('Executive'), findsOneWidget);
    expect(find.text('Pra-Nikah'), findsOneWidget);
    expect(find.text('Korporat'), findsOneWidget);
    expect(find.text('Paket Populer'), findsOneWidget);
    expect(find.text('MCU Executive Gold'), findsOneWidget);
    await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
    await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));

    // Tab 2: Preview Detail
    await tester.tap(find.text('Preview Detail'));
    await tester.pumpAndSettle();
    expect(find.text('Tentang Paket'), findsOneWidget);
    expect(find.text('Isi Pemeriksaan'), findsOneWidget);
    expect(find.text('Pesan'), findsOneWidget);

    // Tab 3: Preview Booking
    await tester.tap(find.text('Preview Booking'));
    await tester.pumpAndSettle();
    expect(find.text('Pilih Jadwal'), findsOneWidget);
    expect(find.text('Penuh'), findsOneWidget);
    expect(find.text('Sisa 2'), findsOneWidget);
    expect(find.text('Pembayaran dilakukan di klinik'), findsOneWidget);
    expect(find.text('Konfirmasi Booking'), findsOneWidget);
  });
}
