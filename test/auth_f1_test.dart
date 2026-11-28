import 'package:flutter_test/flutter_test.dart';
import 'package:mcu_care/core/router/app_router.dart';
import 'package:mcu_care/core/router/app_routes.dart';
import 'package:mcu_care/features/auth/data/mock_auth_repository.dart';
import 'package:mcu_care/features/auth/models/auth_exceptions.dart';
import 'package:mcu_care/features/auth/models/auth_session.dart';
import 'package:mcu_care/features/auth/models/patient_profile.dart';
import 'package:mcu_care/features/auth/utils/pin_validator.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('PinValidator', () {
    test('rejects non-6-digit, identical digits, and sequential digits', () {
      expect(PinValidator.validateNewPin(''), isNotNull);
      expect(PinValidator.validateNewPin('12345'), isNotNull);
      expect(PinValidator.validateNewPin('1234567'), isNotNull);
      expect(PinValidator.validateNewPin('12ab56'), isNotNull);
      expect(PinValidator.validateNewPin('111111'), isNotNull);
      expect(PinValidator.validateNewPin('000000'), isNotNull);
      expect(PinValidator.validateNewPin('123456'), isNotNull);
      expect(PinValidator.validateNewPin('654321'), isNotNull);
      expect(PinValidator.validateNewPin('012345'), isNotNull);
      expect(PinValidator.validateNewPin('987654'), isNotNull);
    });

    test('accepts strong 6-digit PIN and validates confirmation match', () {
      expect(PinValidator.validateNewPin('246810'), isNull);
      expect(PinValidator.validateNewPin('482913'), isNull);
      expect(PinValidator.validateConfirmPin('482913', '482913'), isNull);
      expect(PinValidator.validateConfirmPin('482914', '482913'), isNotNull);
    });
  });

  group('PatientProfile.nikMasked', () {
    test('masks middle 8 digits in 3279********0004 format', () {
      final profile = PatientProfile(
        id: 'p1',
        name: 'Budi Pratama',
        nik: '3279011508920004',
        dob: DateTime(1992, 8, 15),
        gender: Gender.M,
        phone: '081234567890',
      );
      expect(profile.nikMasked, '3279********0004');
    });
  });

  group('AppRouter redirect (3 states)', () {
    test('State 1: no clinic selected -> redirects to /select-clinic', () {
      expect(
        AppRouter.computeRedirect(
          location: AppRoutes.login,
          isInitialized: true,
          hasFacility: false,
          isAuthenticated: false,
        ),
        AppRoutes.selectClinic,
      );
      expect(
        AppRouter.computeRedirect(
          location: AppRoutes.home,
          isInitialized: true,
          hasFacility: false,
          isAuthenticated: false,
        ),
        AppRoutes.selectClinic,
      );
      expect(
        AppRouter.computeRedirect(
          location: AppRoutes.selectClinic,
          isInitialized: true,
          hasFacility: false,
          isAuthenticated: false,
        ),
        isNull,
      );
    });

    test('State 2: clinic selected without session -> redirects to /login', () {
      expect(
        AppRouter.computeRedirect(
          location: AppRoutes.splash,
          isInitialized: true,
          hasFacility: true,
          isAuthenticated: false,
        ),
        AppRoutes.login,
      );
      expect(
        AppRouter.computeRedirect(
          location: AppRoutes.home,
          isInitialized: true,
          hasFacility: true,
          isAuthenticated: false,
        ),
        AppRoutes.login,
      );
      expect(
        AppRouter.computeRedirect(
          location: AppRoutes.register,
          isInitialized: true,
          hasFacility: true,
          isAuthenticated: false,
        ),
        isNull,
      );
      expect(
        AppRouter.computeRedirect(
          location: AppRoutes.otp,
          isInitialized: true,
          hasFacility: true,
          isAuthenticated: false,
        ),
        isNull,
      );
    });

    test('State 3: authenticated -> blocks auth routes & redirects to /home', () {
      for (final authRoute in [
        AppRoutes.splash,
        AppRoutes.selectClinic,
        AppRoutes.login,
        AppRoutes.register,
        AppRoutes.otp,
        AppRoutes.forgotPin,
        AppRoutes.resetPin,
      ]) {
        expect(
          AppRouter.computeRedirect(
            location: authRoute,
            isInitialized: true,
            hasFacility: true,
            isAuthenticated: true,
          ),
          AppRoutes.home,
          reason: '$authRoute must redirect to /home when authenticated',
        );
      }

      expect(
        AppRouter.computeRedirect(
          location: AppRoutes.home,
          isInitialized: true,
          hasFacility: true,
          isAuthenticated: true,
        ),
        isNull,
      );
    });
  });

  group('MockAuthRepository business rules', () {
    test('locks account for 15 minutes after 5 consecutive wrong PIN attempts',
        () async {
      final fixedNow = DateTime(2026, 11, 22, 10, 0, 0);
      final repo = MockAuthRepository(
        simulatedDelay: Duration.zero,
        clock: () => fixedNow,
      );

      // Attempts 1..4 -> generic InvalidCredentialsException
      for (var i = 0; i < 4; i++) {
        await expectLater(
          repo.login(
            facilityId: 'fac-sentra-01',
            identifier: '3279011508920004',
            pin: '999999',
          ),
          throwsA(isA<InvalidCredentialsException>()),
        );
      }

      // Attempt 5 -> AccountLockedException for 15 minutes
      await expectLater(
        repo.login(
          facilityId: 'fac-sentra-01',
          identifier: '3279011508920004',
          pin: '999999',
        ),
        throwsA(
          isA<AccountLockedException>().having(
            (e) => e.remainingMinutes(fixedNow),
            'remainingMinutes',
            15,
          ),
        ),
      );

      // Even correct PIN is blocked while locked
      await expectLater(
        repo.login(
          facilityId: 'fac-sentra-01',
          identifier: '3279011508920004',
          pin: '246810',
        ),
        throwsA(isA<AccountLockedException>()),
      );
    });

    test('rejects duplicate NIK and duplicate WhatsApp in the same clinic',
        () async {
      final repo = MockAuthRepository(simulatedDelay: Duration.zero);

      await expectLater(
        repo.register(
          facilityId: 'fac-sentra-01',
          name: 'Duplikat NIK',
          nik: '3279011508920004',
          dob: DateTime(1995, 5, 10),
          gender: Gender.F,
          phone: '081999888777',
          pin: '482913',
          agreedTerms: true,
          agreedPrivacy: true,
        ),
        throwsA(
          isA<DuplicateAccountException>().having(
            (e) => e.field,
            'field',
            DuplicateField.nik,
          ),
        ),
      );

      await expectLater(
        repo.register(
          facilityId: 'fac-sentra-01',
          name: 'Duplikat WA',
          nik: '3279011508929999',
          dob: DateTime(1995, 5, 10),
          gender: Gender.F,
          phone: '081234567890',
          pin: '482913',
          agreedTerms: true,
          agreedPrivacy: true,
        ),
        throwsA(
          isA<DuplicateAccountException>().having(
            (e) => e.field,
            'field',
            DuplicateField.phone,
          ),
        ),
      );
    });

    test('rejects wrong OTP up to 5 attempts, accepts 123456, never stores PIN',
        () async {
      final repo = MockAuthRepository(simulatedDelay: Duration.zero);

      await repo.register(
        facilityId: 'fac-sentra-01',
        name: 'Siti Rahmawati',
        nik: '3273011205960009',
        dob: DateTime(1996, 5, 12),
        gender: Gender.F,
        phone: '081398765432',
        pin: '482913',
        agreedTerms: true,
        agreedPrivacy: true,
      );
      await repo.requestOtp(
        facilityId: 'fac-sentra-01',
        phone: '081398765432',
        purpose: OtpPurpose.register,
      );

      // Consent version "1.0" recorded
      final consent = repo.getRecordedConsent(
        'fac-sentra-01',
        '3273011205960009',
      );
      expect(consent?.terms, isTrue);
      expect(consent?.privacy, isTrue);
      expect(consent?.version, '1.0');

      // Wrong OTP 4 times -> decrements remaining attempts
      for (var expectedLeft = 4; expectedLeft >= 1; expectedLeft--) {
        await expectLater(
          repo.verifyOtp(
            facilityId: 'fac-sentra-01',
            phone: '081398765432',
            code: '000000',
            purpose: OtpPurpose.register,
          ),
          throwsA(
            isA<InvalidOtpException>().having(
              (e) => e.remainingAttempts,
              'remainingAttempts',
              expectedLeft,
            ),
          ),
        );
      }

      // 5th wrong attempt -> max attempts reached
      await expectLater(
        repo.verifyOtp(
          facilityId: 'fac-sentra-01',
          phone: '081398765432',
          code: '000000',
          purpose: OtpPurpose.register,
        ),
        throwsA(
          isA<InvalidOtpException>().having(
            (e) => e.isMaxAttemptsReached,
            'isMaxAttemptsReached',
            isTrue,
          ),
        ),
      );

      // Re-request OTP -> verify 123456 succeeds & stores ONLY session token (never PIN)
      await repo.requestOtp(
        facilityId: 'fac-sentra-01',
        phone: '081398765432',
        purpose: OtpPurpose.register,
      );
      final session = await repo.verifyOtp(
        facilityId: 'fac-sentra-01',
        phone: '081398765432',
        code: '123456',
        purpose: OtpPurpose.register,
      );
      expect(session, isNotNull);
      expect(session!.token, isNotEmpty);

      final prefs = await SharedPreferences.getInstance();
      final persisted = prefs.getString('mcu_care_auth_session_v1') ?? '';
      expect(persisted, contains(session.token));
      expect(persisted, isNot(contains('482913')));
    });
  });
}
