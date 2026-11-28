import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mcu_care/core/utils/formatters.dart';
import 'package:mcu_care/core/widgets/initials_avatar.dart';
import 'package:mcu_care/features/auth/data/mock_auth_repository.dart';
import 'package:mcu_care/features/auth/models/auth_exceptions.dart';
import 'package:mcu_care/features/auth/models/auth_session.dart';
import 'package:mcu_care/features/auth/models/patient_profile.dart';
import 'package:mcu_care/features/auth/providers/auth_provider.dart';
import 'package:mcu_care/features/booking/data/mock_booking_repository.dart';
import 'package:mcu_care/features/booking/providers/booking_provider.dart';
import 'package:mcu_care/features/clinic/data/mock_facility_repository.dart';
import 'package:mcu_care/features/home/data/mock_notification_repository.dart';
import 'package:mcu_care/features/home/data/mock_package_repository.dart';
import 'package:mcu_care/features/home/models/app_notification.dart';
import 'package:mcu_care/features/home/providers/notification_provider.dart';
import 'package:mcu_care/features/profile/utils/app_version_reader.dart';
import 'package:mcu_care/features/profile/utils/contact_launcher.dart';
import 'package:mcu_care/features/results/data/mock_result_repository.dart';
import 'package:mcu_care/main.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _FakeContactLauncher implements ContactLauncher {
  final List<Uri> launchedUris = [];
  bool shouldSucceed = true;

  @override
  Future<bool> launchExternal(Uri uri) async {
    launchedUris.add(uri);
    return shouldSucceed;
  }
}

class _FakeVersionReader implements AppVersionReader {
  const _FakeVersionReader([this.label = 'v1.0.0 (1)']);

  final String label;

  @override
  Future<String> getVersionLabel() async => label;
}

void main() {
  setUpAll(() async {
    GoogleFonts.config.allowRuntimeFetching = false;
    await initializeDateFormatting('id_ID');
  });

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('Tahap F6: Auth changePin, deleteAccount & formatPhoneMasked', () {
    test(
        'changePin succeeds, counts wrong current PIN toward 5-attempt lockout, rejects same PIN and weak PIN',
        () async {
      final fixedNow = DateTime(2026, 11, 23, 10, 0);
      final repo = MockAuthRepository(
        simulatedDelay: Duration.zero,
        clock: () => fixedNow,
      );

      // 1. PIN baru lemah ditolak
      await expectLater(
        repo.changePin(
          facilityId: 'fac-sentra-01',
          patientId: 'pat-contoh-001',
          currentPin: '246810',
          newPin: '123456',
        ),
        throwsA(isA<WeakPinException>()),
      );
      await expectLater(
        repo.changePin(
          facilityId: 'fac-sentra-01',
          patientId: 'pat-contoh-001',
          currentPin: '246810',
          newPin: '111111',
        ),
        throwsA(isA<WeakPinException>()),
      );

      // 2. PIN baru sama dengan PIN lama ditolak
      await expectLater(
        repo.changePin(
          facilityId: 'fac-sentra-01',
          patientId: 'pat-contoh-001',
          currentPin: '246810',
          newPin: '246810',
        ),
        throwsA(isA<SamePinException>()),
      );

      // 3. Sukses ubah PIN -> bisa login dengan PIN baru, gagal dengan PIN lama
      await repo.changePin(
        facilityId: 'fac-sentra-01',
        patientId: 'pat-contoh-001',
        currentPin: '246810',
        newPin: '592841',
      );
      final session = await repo.login(
        facilityId: 'fac-sentra-01',
        identifier: '3279011508920004',
        pin: '592841',
      );
      expect(session.patient.id, 'pat-contoh-001');

      // 4. PIN saat ini salah dihitung ke kunci akun (5 kali -> AccountLockedException)
      for (var i = 0; i < 4; i++) {
        await expectLater(
          repo.changePin(
            facilityId: 'fac-sentra-01',
            patientId: 'pat-contoh-001',
            currentPin: '000001',
            newPin: '839204',
          ),
          throwsA(isA<WrongPinException>()),
        );
      }
      await expectLater(
        repo.changePin(
          facilityId: 'fac-sentra-01',
          patientId: 'pat-contoh-001',
          currentPin: '000001',
          newPin: '839204',
        ),
        throwsA(isA<AccountLockedException>()),
      );

      // Login juga terkunci karena satu hitungan kunci akun yang sama
      await expectLater(
        repo.login(
          facilityId: 'fac-sentra-01',
          identifier: '3279011508920004',
          pin: '592841',
        ),
        throwsA(isA<AccountLockedException>()),
      );
    });

    test('formatPhoneMasked formats Indonesian phone numbers as "+62 812 •••• 3456"',
        () {
      expect(formatPhoneMasked('081200003456'), '+62 812 •••• 3456');
      expect(formatPhoneMasked('+6281299993456'), '+62 812 •••• 3456');
      expect(formatPhoneMasked('6281234567890'), '+62 812 •••• 7890');
      expect(formatPhoneMasked('0812-3456-7890'), '+62 812 •••• 7890');
    });

    test(
        'deleteAccount rejects when blocking booking exists; succeeds without blocking booking, clears session & local data, old login fails, and same NIK can register new account',
        () async {
      final fixedNow = DateTime(2026, 11, 23, 10, 0);
      final authRepo = MockAuthRepository(
        simulatedDelay: Duration.zero,
        clock: () => fixedNow,
      );
      final bookingRepo = MockBookingRepository(
        simulatedDelay: Duration.zero,
        clock: () => fixedNow,
      );
      final authProvider = AuthProvider(repository: authRepo);
      final bookingProvider = BookingProvider(repository: bookingRepo);

      await authProvider.login(
        facilityId: 'fac-sentra-01',
        identifier: '3279011508920004',
        pin: '246810',
      );
      await bookingProvider.markResultViewed('bkg-hist-2026-01');

      // 1. Ditolak saat ada booking yang memblokir
      await expectLater(
        authProvider.deleteAccount(
          pin: '246810',
          hasBlockingBooking: true,
        ),
        throwsA(isA<ActiveBookingBlockingDeletionException>()),
      );
      expect(authProvider.isAuthenticated, isTrue);

      // 2. PIN salah ditolak
      await expectLater(
        authProvider.deleteAccount(
          pin: '999999',
          hasBlockingBooking: false,
        ),
        throwsA(isA<WrongPinException>()),
      );

      // 3. Sukses tanpa booking memblokir -> sesi & data lokal bersih, akun dianonimkan
      await authProvider.deleteAccount(
        pin: '246810',
        hasBlockingBooking: false,
        onClearLocalUserData: bookingProvider.clearLocalUserData,
      );

      expect(authProvider.isAuthenticated, isFalse);
      expect(authProvider.consumePendingLoginMessage(), 'Akun telah dihapus');
      expect(await authRepo.getSavedSession(), isNull);
      expect(authRepo.isAccountDeleted('pat-contoh-001'), isTrue);
      expect(authRepo.getStoredNameById('pat-contoh-001'), 'Pengguna Terhapus');

      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getStringList(BookingProvider.viewedResultIdsStorageKey), isNull);

      // 4. Login lama gagal dengan pesan umum
      await expectLater(
        authRepo.login(
          facilityId: 'fac-sentra-01',
          identifier: '3279011508920004',
          pin: '246810',
        ),
        throwsA(isA<InvalidCredentialsException>()),
      );

      // 5. NIK & nomor sama bisa mendaftar sebagai akun BARU
      final newProfile = await authRepo.register(
        facilityId: 'fac-sentra-01',
        name: 'Budi Akun Baru',
        nik: '3279011508920004',
        dob: DateTime(1992, 8, 15),
        gender: Gender.M,
        phone: '081234567890',
        pin: '592841',
        agreedTerms: true,
        agreedPrivacy: true,
      );
      await authRepo.requestOtp(
        facilityId: 'fac-sentra-01',
        phone: '081234567890',
        purpose: OtpPurpose.register,
      );
      final newSession = await authRepo.verifyOtp(
        facilityId: 'fac-sentra-01',
        phone: '081234567890',
        code: '123456',
        purpose: OtpPurpose.register,
      );
      expect(newProfile.id, isNot('pat-contoh-001'));
      expect(newSession?.patient.id, newProfile.id);

      authProvider.dispose();
      bookingProvider.dispose();
    });

    test('groupNotificationsByDate groups into Hari ini, Kemarin, Sebelumnya sorted newest first',
        () {
      final now = DateTime(2026, 11, 23, 14, 0);
      final items = [
        AppNotification(
          id: 'old',
          title: 'Lama',
          body: 'Minggu lalu',
          createdAt: DateTime(2026, 11, 18, 9, 0),
        ),
        AppNotification(
          id: 'today-1',
          title: 'Hari Ini 1',
          body: 'Baru saja',
          createdAt: DateTime(2026, 11, 23, 13, 30),
        ),
        AppNotification(
          id: 'yesterday',
          title: 'Kemarin',
          body: 'Kemarin sore',
          createdAt: DateTime(2026, 11, 22, 16, 0),
        ),
        AppNotification(
          id: 'today-2',
          title: 'Hari Ini 2',
          body: 'Pagi',
          createdAt: DateTime(2026, 11, 23, 9, 0),
        ),
      ];

      final groups = groupNotificationsByDate(items, now);
      expect(groups.map((g) => g.label).toList(), [
        'Hari ini',
        'Kemarin',
        'Sebelumnya',
      ]);
      expect(groups[0].items.map((e) => e.id).toList(), ['today-1', 'today-2']);
      expect(groups[1].items.map((e) => e.id).toList(), ['yesterday']);
      expect(groups[2].items.map((e) => e.id).toList(), ['old']);
    });

    test('no monospace TextStyle exists anywhere in lib/', () {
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
  });

  group('Tahap F6: Widget tests (Profil, Ubah PIN, Notifikasi, Hapus Akun)', () {
    Future<void> loginToHome(
      WidgetTester tester, {
      required DateTime fixedNow,
      required MockAuthRepository authRepo,
      required MockPackageRepository packageRepo,
      required MockBookingRepository bookingRepo,
      required MockNotificationRepository notificationRepo,
      required MockResultRepository resultRepo,
      required _FakeContactLauncher contactLauncher,
    }) async {
      await tester.pumpWidget(
        McuCareApp(
          clock: () => fixedNow,
          facilityRepository:
              MockFacilityRepository(simulatedDelay: Duration.zero),
          authRepository: authRepo,
          packageRepository: packageRepo,
          bookingRepository: bookingRepo,
          notificationRepository: notificationRepo,
          resultRepository: resultRepo,
          contactLauncher: contactLauncher,
          appVersionReader: const _FakeVersionReader('v1.0.0 (1)'),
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
        'Home avatar opens /profile without raw NIK/phone, Ubah PIN works, contact launcher works, and a11y passes',
        (WidgetTester tester) async {
      final fixedNow = DateTime(2026, 11, 23, 14, 0);
      final authRepo = MockAuthRepository(
        simulatedDelay: Duration.zero,
        clock: () => fixedNow,
      );
      final packageRepo = MockPackageRepository(simulatedDelay: Duration.zero);
      final bookingRepo = MockBookingRepository(
        simulatedDelay: Duration.zero,
        clock: () => fixedNow,
      );
      final notificationRepo = MockNotificationRepository(
        simulatedDelay: Duration.zero,
        clock: () => fixedNow,
      );
      final resultRepo = MockResultRepository(
        bookingRepository: bookingRepo,
        simulatedDelay: Duration.zero,
      );
      final fakeLauncher = _FakeContactLauncher();

      await loginToHome(
        tester,
        fixedNow: fixedNow,
        authRepo: authRepo,
        packageRepo: packageRepo,
        bookingRepo: bookingRepo,
        notificationRepo: notificationRepo,
        resultRepo: resultRepo,
        contactLauncher: fakeLauncher,
      );

      // 1. Ketuk avatar Beranda -> buka /profile
      await tester.tap(find.byType(InitialsAvatar));
      await tester.pumpAndSettle();

      expect(find.text('Profil'), findsOneWidget);
      expect(find.text('Data Diri'), findsOneWidget);
      expect(find.text('3279 •••• •••• 0004'), findsOneWidget);
      expect(find.text('+62 812 •••• 7890'), findsOneWidget);
      // TIDAK boleh tampil NIK penuh atau nomor WA penuh pasien di mana pun
      expect(find.textContaining('3279011508920004'), findsNothing);
      expect(find.textContaining('081234567890'), findsNothing);
      expect(find.text('3 belum dibaca'), findsOneWidget);

      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));

      // 2. Uji Hubungi Klinik & WhatsApp
      await tester.ensureVisible(find.text('Hubungi Klinik'));
      await tester.tap(find.text('Hubungi Klinik'));
      await tester.pumpAndSettle();
      expect(fakeLauncher.launchedUris.last.scheme, 'tel');

      await tester.tap(find.text('WhatsApp'));
      await tester.pumpAndSettle();
      expect(fakeLauncher.launchedUris.last.host, 'wa.me');

      // 3. Buka Ubah PIN
      await tester.ensureVisible(find.text('Ubah PIN'));
      await tester.tap(find.text('Ubah PIN'));
      await tester.pumpAndSettle();

      expect(find.text('Ubah PIN'), findsOneWidget);
      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));

      final pinFields = find.byType(TextFormField);
      await tester.enterText(pinFields.at(0), '246810');
      await tester.enterText(pinFields.at(1), '592841');
      await tester.enterText(pinFields.at(2), '592841');
      await tester.ensureVisible(find.text('Simpan PIN'));
      await tester.tap(find.text('Simpan PIN'));
      await tester.pumpAndSettle();

      expect(find.text('PIN berhasil diubah'), findsOneWidget);
      expect(find.text('Profil'), findsOneWidget);
    });

    testWidgets(
        'Notifications screen groups items, markAllRead drops unreadCount to 0, tap opens payload route, and meets a11y guidelines',
        (WidgetTester tester) async {
      final fixedNow = DateTime(2026, 11, 23, 14, 0);
      final authRepo = MockAuthRepository(
        simulatedDelay: Duration.zero,
        clock: () => fixedNow,
      );
      final packageRepo = MockPackageRepository(simulatedDelay: Duration.zero);
      final bookingRepo = MockBookingRepository(
        simulatedDelay: Duration.zero,
        clock: () => fixedNow,
      );
      final notificationRepo = MockNotificationRepository(
        simulatedDelay: Duration.zero,
        clock: () => fixedNow,
      );
      final resultRepo = MockResultRepository(
        bookingRepository: bookingRepo,
        simulatedDelay: Duration.zero,
      );
      final fakeLauncher = _FakeContactLauncher();

      await loginToHome(
        tester,
        fixedNow: fixedNow,
        authRepo: authRepo,
        packageRepo: packageRepo,
        bookingRepo: bookingRepo,
        notificationRepo: notificationRepo,
        resultRepo: resultRepo,
        contactLauncher: fakeLauncher,
      );

      await tester.tap(find.byTooltip('Notifikasi'));
      await tester.pumpAndSettle();

      expect(find.text('Hari ini'), findsOneWidget);
      expect(find.text('Kemarin'), findsOneWidget);
      expect(find.text('Hasil MCU Executive Gold Siap'), findsOneWidget);

      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));

      // Tandai semua dibaca -> unreadCount turun ke 0 & tombol nonaktif
      await tester.tap(find.text('Tandai semua dibaca'));
      await tester.pumpAndSettle();

      final notifCtx = tester.element(find.text('Notifikasi').first);
      expect(notifCtx.read<NotificationProvider>().unreadCount, 0);
      final markAllBtn = tester.widget<TextButton>(
        find.widgetWithText(TextButton, 'Tandai semua dibaca'),
      );
      expect(markAllBtn.onPressed, isNull);

      // Ketuk notifikasi berpayload rute -> membuka Detail Hasil
      await tester.tap(find.text('Hasil MCU Executive Gold Siap'));
      await tester.pumpAndSettle();
      expect(find.text('Detail Hasil'), findsOneWidget);
    });

    testWidgets(
        'DeleteAccountScreen shows blocked state with active booking, disables button until PIN & checkbox filled, deletes account to /login, and meets a11y',
        (WidgetTester tester) async {
      final fixedNow = DateTime(2026, 11, 23, 14, 0);
      final authRepo = MockAuthRepository(
        simulatedDelay: Duration.zero,
        clock: () => fixedNow,
      );
      final packageRepo = MockPackageRepository(simulatedDelay: Duration.zero);
      final bookingRepo = MockBookingRepository(
        simulatedDelay: Duration.zero,
        clock: () => fixedNow,
      );
      final notificationRepo = MockNotificationRepository(
        simulatedDelay: Duration.zero,
        clock: () => fixedNow,
      );
      final resultRepo = MockResultRepository(
        bookingRepository: bookingRepo,
        simulatedDelay: Duration.zero,
      );
      final fakeLauncher = _FakeContactLauncher();

      // Buat booking aktif dulu agar terblokir
      final pkg =
          (await packageRepo.getPackages(facilityId: 'fac-sentra-01')).first;
      final slots =
          await bookingRepo.getAvailableSlots(facilityId: 'fac-sentra-01');
      final slot = slots.firstWhere(
        (s) => s.date.day == 24 && s.sessionLabel == '08:30 – 09:30',
      );
      final activeBooking = await bookingRepo.createBooking(
        facilityId: 'fac-sentra-01',
        patientId: 'pat-contoh-001',
        package: pkg,
        slot: slot,
      );

      await loginToHome(
        tester,
        fixedNow: fixedNow,
        authRepo: authRepo,
        packageRepo: packageRepo,
        bookingRepo: bookingRepo,
        notificationRepo: notificationRepo,
        resultRepo: resultRepo,
        contactLauncher: fakeLauncher,
      );

      // Buka Profil -> Hapus Akun -> tampil keadaan terblokir tanpa form
      await tester.tap(find.byType(InitialsAvatar));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Hapus Akun'));
      await tester.tap(find.text('Hapus Akun'));
      await tester.pumpAndSettle();

      expect(
        find.text('Selesaikan atau batalkan booking aktif terlebih dahulu'),
        findsOneWidget,
      );
      expect(find.text('Buka E-Tiket'), findsOneWidget);
      expect(find.text('Hapus Akun Saya'), findsNothing);
      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));

      // Batalkan booking aktif -> form Hapus Akun muncul
      await bookingRepo.cancelBooking(
        bookingId: activeBooking.id,
        reason: 'Jadwal berubah',
      );
      await tester.pumpAndSettle();

      expect(find.text('Hapus Akun Saya'), findsOneWidget);
      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));

      // Sebelum PIN & checkbox terisi, tombol wajib nonaktif
      ElevatedButton deleteBtn() => tester.widget<ElevatedButton>(
            find.widgetWithText(ElevatedButton, 'Hapus Akun Saya'),
          );
      expect(deleteBtn().onPressed, isNull);

      // Isi PIN saja -> masih nonaktif
      await tester.enterText(find.byType(TextFormField).first, '246810');
      await tester.pumpAndSettle();
      expect(deleteBtn().onPressed, isNull);

      // Centang checkbox -> tombol aktif
      await tester.tap(find.byType(Checkbox));
      await tester.pumpAndSettle();
      expect(deleteBtn().onPressed, isNotNull);

      // Hapus akun -> kembali ke /login dengan pesan "Akun telah dihapus"
      await tester.ensureVisible(find.text('Hapus Akun Saya'));
      await tester.tap(find.text('Hapus Akun Saya'));
      await tester.pumpAndSettle();

      expect(find.text('Lupa PIN?'), findsOneWidget);
      expect(find.text('Akun telah dihapus'), findsOneWidget);
    });
  });
}
