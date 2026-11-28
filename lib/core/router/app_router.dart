import 'package:flutter/foundation.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../features/auth/presentation/screens/forgot_pin_screen.dart';
import '../../features/auth/presentation/screens/legal_document_screen.dart';
import '../../features/auth/presentation/screens/login_screen.dart';
import '../../features/auth/presentation/screens/otp_screen.dart';
import '../../features/auth/presentation/screens/register_identity_screen.dart';
import '../../features/auth/presentation/screens/reset_pin_screen.dart';
import '../../features/auth/presentation/screens/splash_screen.dart';
import '../../features/auth/providers/auth_provider.dart';
import '../../features/booking/presentation/screens/booking_screen.dart';
import '../../features/booking/presentation/screens/booking_success_screen.dart';
import '../../features/booking/presentation/screens/e_ticket_screen.dart';
import '../../features/clinic/presentation/screens/clinic_link_screen.dart';
import '../../features/clinic/presentation/screens/select_clinic_screen.dart';
import '../../features/clinic/providers/facility_provider.dart';
import '../../features/dev/presentation/screens/component_gallery_screen.dart';
import '../../features/dev/presentation/screens/dev_tools_screen.dart';
import '../../features/home/models/mcu_package.dart';
import '../../features/home/presentation/screens/home_screen.dart';
import '../../features/home/presentation/screens/notifications_screen.dart';
import '../../features/home/presentation/screens/package_detail_screen.dart';
import '../../features/home/presentation/screens/package_list_screen.dart';
import '../../features/profile/presentation/screens/change_pin_screen.dart';
import '../../features/profile/presentation/screens/delete_account_screen.dart';
import '../../features/profile/presentation/screens/profile_screen.dart';
import '../../features/results/presentation/screens/result_detail_screen.dart';
import '../../features/results/presentation/screens/results_list_screen.dart';
import '../../features/tracker/presentation/screens/tracker_screen.dart';
import '../config/app_config.dart';
import '../constants/app_spacing.dart';
import '../theme/app_colors.dart';
import '../widgets/empty_state.dart';
import '../widgets/main_shell_scaffold.dart';
import 'app_routes.dart';

/// Konfigurasi deklaratif [GoRouter] untuk MCU-Care.
///
/// Aturan redirect 3 keadaan:
/// 1. Belum ada klinik -> `/select-clinic`
/// 2. Ada klinik tanpa sesi -> `/login`
/// 3. Ada sesi -> `/home` (rute auth tidak bisa dibuka saat sudah masuk)
class AppRouter {
  AppRouter({
    required this.facilityProvider,
    required this.authProvider,
    this.initialLocation = AppRoutes.splash,
    bool? demoMode,
  })  : demoMode = demoMode ?? AppConfig.isDemoMode,
        _refreshListenable = Listenable.merge([facilityProvider, authProvider]);

  final FacilityProvider facilityProvider;
  final AuthProvider authProvider;
  final String initialLocation;
  final bool demoMode;
  final Listenable _refreshListenable;

  final GlobalKey<NavigatorState> _rootNavigatorKey =
      GlobalKey<NavigatorState>(debugLabel: 'rootNavigator');

  static const Set<String> _authOnlyPaths = {
    AppRoutes.splash,
    AppRoutes.selectClinic,
    AppRoutes.login,
    AppRoutes.register,
    AppRoutes.otp,
    AppRoutes.forgotPin,
    AppRoutes.resetPin,
  };

  static const Set<String> _unauthenticatedAllowedPaths = {
    AppRoutes.login,
    AppRoutes.register,
    AppRoutes.otp,
    AppRoutes.forgotPin,
    AppRoutes.resetPin,
    AppRoutes.terms,
    AppRoutes.privacy,
  };

  static bool isClinicLinkPath(String location) =>
      location.startsWith(AppRoutes.clinicLinkPrefix) &&
      location.length > AppRoutes.clinicLinkPrefix.length;

  static final RegExp _controlCharsPattern = RegExp(r'[\x00-\x1F\x7F]');

  /// Menyaring parameter `?redirect=` agar hanya menerima rute internal aplikasi
  /// yang aman (diawali satu `/`, bukan `//`, tanpa skema/host, tanpa `\`, dan
  /// tanpa karakter kontrol). Selain itu ditolak (`null`).
  static String? sanitizeRedirectTarget(String? raw) {
    if (raw == null || raw.isEmpty) return null;
    if (_controlCharsPattern.hasMatch(raw)) return null;
    if (raw.contains('\\') || raw.toLowerCase().contains('%5c')) return null;
    if (!raw.startsWith('/') || raw.startsWith('//')) return null;
    final parsed = Uri.tryParse(raw);
    if (parsed == null || parsed.hasScheme || parsed.hasAuthority) return null;
    final path = parsed.path;
    if (path.isEmpty ||
        !path.startsWith('/') ||
        path.startsWith('//') ||
        path == AppRoutes.root ||
        path == AppRoutes.splash ||
        path == AppRoutes.selectClinic ||
        path == AppRoutes.login) {
      return null;
    }
    return parsed.toString();
  }

  /// Fungsi redirect murni agar mudah diuji pada unit test.
  static String? computeRedirect({
    required String location,
    required bool isInitialized,
    required bool hasFacility,
    required bool isAuthenticated,
    bool allowDebugGallery = kDebugMode,
    Uri? uri,
  }) {
    if (allowDebugGallery &&
        (location == AppRoutes.devGallery || location == AppRoutes.devTools)) {
      return null;
    }

    final pendingFromQuery = sanitizeRedirectTarget(
      uri?.queryParameters['redirect'],
    );
    final preserveDeepLink = uri != null &&
        location != AppRoutes.root &&
        location != AppRoutes.home &&
        (isClinicLinkPath(location) || !_authOnlyPaths.contains(location));

    if (!isInitialized) {
      if (location == AppRoutes.splash) return null;
      if (preserveDeepLink) {
        return Uri(
          path: AppRoutes.splash,
          queryParameters: {'redirect': uri.toString()},
        ).toString();
      }
      return AppRoutes.splash;
    }

    // Tautan klinik `/k/:code` diproses oleh ClinicLinkScreen tanpa diblokir
    // meskipun klinik belum terpilih atau sesi sudah ada.
    if (isClinicLinkPath(location)) {
      return null;
    }

    // Kembalikan ke deep link awal setelah inisialisasi dari `/splash` selesai.
    if (location == AppRoutes.splash && pendingFromQuery != null) {
      final targetUri = Uri.parse(pendingFromQuery);
      if (isClinicLinkPath(targetUri.path)) {
        return pendingFromQuery;
      }
      if (!hasFacility) {
        return Uri(
          path: AppRoutes.selectClinic,
          queryParameters: {'redirect': pendingFromQuery},
        ).toString();
      }
      if (!isAuthenticated) {
        if (_unauthenticatedAllowedPaths.contains(targetUri.path)) {
          return pendingFromQuery;
        }
        return Uri(
          path: AppRoutes.login,
          queryParameters: {'redirect': pendingFromQuery},
        ).toString();
      }
      if (_authOnlyPaths.contains(targetUri.path)) {
        return AppRoutes.home;
      }
      return pendingFromQuery;
    }

    if (!hasFacility) {
      if (location == AppRoutes.selectClinic) return null;
      final preservedTarget =
          pendingFromQuery ?? (preserveDeepLink ? uri.toString() : null);
      if (preservedTarget != null) {
        return Uri(
          path: AppRoutes.selectClinic,
          queryParameters: {'redirect': preservedTarget},
        ).toString();
      }
      return AppRoutes.selectClinic;
    }

    if (!isAuthenticated) {
      if (_unauthenticatedAllowedPaths.contains(location)) {
        return null;
      }
      final preservedTarget =
          pendingFromQuery ?? (preserveDeepLink ? uri.toString() : null);
      if (preservedTarget != null) {
        return Uri(
          path: AppRoutes.login,
          queryParameters: {'redirect': preservedTarget},
        ).toString();
      }
      return AppRoutes.login;
    }

    if (location == AppRoutes.root || _authOnlyPaths.contains(location)) {
      if (pendingFromQuery != null) {
        final targetUri = Uri.parse(pendingFromQuery);
        if (!_authOnlyPaths.contains(targetUri.path)) {
          return pendingFromQuery;
        }
      }
      return AppRoutes.home;
    }

    return null;
  }

  late final GoRouter router = GoRouter(
    navigatorKey: _rootNavigatorKey,
    initialLocation: initialLocation,
    debugLogDiagnostics: false,
    refreshListenable: _refreshListenable,
    redirect: _handleRedirect,
    routes: [
      if (kDebugMode)
        GoRoute(
          path: AppRoutes.devGallery,
          name: AppRoutes.devGalleryName,
          pageBuilder: (context, state) {
            final tabParam = state.uri.queryParameters['tab'];
            final fullscreen = state.uri.queryParameters['fullscreen'] == '1';
            final initialTab = switch (tabParam) {
              'home' => 1,
              'detail' => 2,
              'booking' => 3,
              _ => 0,
            };
            return _buildFadeSlidePage(
              key: state.pageKey,
              child: ComponentGalleryScreen(
                initialTabIndex: initialTab,
                hideGalleryBar: fullscreen,
              ),
            );
          },
        ),
      if (kDebugMode)
        GoRoute(
          path: AppRoutes.devTools,
          name: AppRoutes.devToolsName,
          pageBuilder: (context, state) => _buildFadeSlidePage(
            key: state.pageKey,
            child: const DevToolsScreen(),
          ),
        ),
      if (demoMode)
        GoRoute(
          path: AppRoutes.demoTools,
          name: AppRoutes.demoToolsName,
          parentNavigatorKey: _rootNavigatorKey,
          pageBuilder: (context, state) => _buildFadeSlidePage(
            key: state.pageKey,
            child: const DevToolsScreen(isDemoMode: true),
          ),
        ),
      GoRoute(
        path: AppRoutes.splash,
        name: AppRoutes.splashName,
        pageBuilder: (context, state) => _buildFadeSlidePage(
          key: state.pageKey,
          child: const SplashScreen(),
        ),
      ),
      GoRoute(
        path: AppRoutes.selectClinic,
        name: AppRoutes.selectClinicName,
        pageBuilder: (context, state) => _buildFadeSlidePage(
          key: state.pageKey,
          child: const SelectClinicScreen(),
        ),
      ),
      GoRoute(
        path: AppRoutes.clinicLinkPath,
        name: AppRoutes.clinicLinkName,
        pageBuilder: (context, state) => _buildFadeSlidePage(
          key: state.pageKey,
          child: ClinicLinkScreen(
            code: state.pathParameters['code'] ?? '',
          ),
        ),
      ),
      GoRoute(
        path: AppRoutes.login,
        name: AppRoutes.loginName,
        pageBuilder: (context, state) => _buildFadeSlidePage(
          key: state.pageKey,
          child: LoginScreen(
            successMessage: state.extra is String ? state.extra as String : null,
            demoMode: demoMode,
          ),
        ),
      ),
      GoRoute(
        path: AppRoutes.register,
        name: AppRoutes.registerName,
        pageBuilder: (context, state) => _buildFadeSlidePage(
          key: state.pageKey,
          child: const RegisterIdentityScreen(),
        ),
      ),
      GoRoute(
        path: AppRoutes.otp,
        name: AppRoutes.otpName,
        pageBuilder: (context, state) => _buildFadeSlidePage(
          key: state.pageKey,
          child: const OtpScreen(),
        ),
      ),
      GoRoute(
        path: AppRoutes.forgotPin,
        name: AppRoutes.forgotPinName,
        pageBuilder: (context, state) => _buildFadeSlidePage(
          key: state.pageKey,
          child: const ForgotPinScreen(),
        ),
      ),
      GoRoute(
        path: AppRoutes.resetPin,
        name: AppRoutes.resetPinName,
        pageBuilder: (context, state) => _buildFadeSlidePage(
          key: state.pageKey,
          child: const ResetPinScreen(),
        ),
      ),
      GoRoute(
        path: AppRoutes.terms,
        name: AppRoutes.termsName,
        pageBuilder: (context, state) => _buildFadeSlidePage(
          key: state.pageKey,
          child: const LegalDocumentScreen(title: 'Syarat & Ketentuan'),
        ),
      ),
      GoRoute(
        path: AppRoutes.privacy,
        name: AppRoutes.privacyName,
        pageBuilder: (context, state) => _buildFadeSlidePage(
          key: state.pageKey,
          child: const LegalDocumentScreen(title: 'Kebijakan Privasi'),
        ),
      ),

      // -----------------------------------------------------------------------
      // Rute Tahap F2b di luar Shell Navigasi Bawah
      // -----------------------------------------------------------------------
      GoRoute(
        path: AppRoutes.packages,
        name: AppRoutes.packagesName,
        parentNavigatorKey: _rootNavigatorKey,
        pageBuilder: (context, state) {
          final categorySlug = state.uri.queryParameters['category'];
          return _buildFadeSlidePage(
            key: state.pageKey,
            child: PackageListScreen(
              initialCategory: PackageCategory.fromSlug(categorySlug),
            ),
          );
        },
      ),
      GoRoute(
        path: AppRoutes.packageDetailPath,
        name: AppRoutes.packageDetailName,
        parentNavigatorKey: _rootNavigatorKey,
        pageBuilder: (context, state) {
          final packageId = state.pathParameters['id'] ?? '';
          return _buildFadeSlidePage(
            key: state.pageKey,
            child: PackageDetailScreen(packageId: packageId),
          );
        },
      ),
      // PENTING: /booking/success/:bookingId HARUS didaftarkan SEBELUM /booking/:packageId
      GoRoute(
        path: AppRoutes.bookingSuccessPath,
        name: AppRoutes.bookingSuccessName,
        parentNavigatorKey: _rootNavigatorKey,
        pageBuilder: (context, state) {
          final bookingId = state.pathParameters['bookingId'] ?? '';
          return NoTransitionPage<void>(
            key: state.pageKey,
            child: BookingSuccessScreen(bookingId: bookingId),
          );
        },
      ),
      GoRoute(
        path: AppRoutes.bookingFormPath,
        name: AppRoutes.bookingFormName,
        parentNavigatorKey: _rootNavigatorKey,
        pageBuilder: (context, state) {
          final packageId = state.pathParameters['packageId'] ?? '';
          return _buildFadeSlidePage(
            key: state.pageKey,
            child: BookingScreen(packageId: packageId),
          );
        },
      ),
      GoRoute(
        path: AppRoutes.notifications,
        name: AppRoutes.notificationsName,
        parentNavigatorKey: _rootNavigatorKey,
        pageBuilder: (context, state) => _buildFadeSlidePage(
          key: state.pageKey,
          child: const NotificationsScreen(),
        ),
      ),
      GoRoute(
        path: AppRoutes.resultDetailPath,
        name: AppRoutes.resultDetailName,
        parentNavigatorKey: _rootNavigatorKey,
        pageBuilder: (context, state) {
          final bookingId = state.pathParameters['bookingId'] ?? '';
          return _buildFadeSlidePage(
            key: state.pageKey,
            child: ResultDetailScreen(bookingId: bookingId),
          );
        },
      ),

      // -----------------------------------------------------------------------
      // Rute Tahap F6 (Profil, Ubah PIN, Hapus Akun) di luar Shell
      // -----------------------------------------------------------------------
      GoRoute(
        path: AppRoutes.profile,
        name: AppRoutes.profileName,
        parentNavigatorKey: _rootNavigatorKey,
        pageBuilder: (context, state) => _buildFadeSlidePage(
          key: state.pageKey,
          child: ProfileScreen(demoMode: demoMode),
        ),
        routes: [
          GoRoute(
            path: 'change-pin',
            name: AppRoutes.changePinName,
            parentNavigatorKey: _rootNavigatorKey,
            pageBuilder: (context, state) => _buildFadeSlidePage(
              key: state.pageKey,
              child: const ChangePinScreen(),
            ),
          ),
          GoRoute(
            path: 'delete-account',
            name: AppRoutes.deleteAccountName,
            parentNavigatorKey: _rootNavigatorKey,
            pageBuilder: (context, state) => _buildFadeSlidePage(
              key: state.pageKey,
              child: const DeleteAccountScreen(),
            ),
          ),
        ],
      ),

      // -----------------------------------------------------------------------
      // Persistent Main Bottom Navigation Shell (4 Tab Utama)
      // -----------------------------------------------------------------------
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) {
          return MainShellScaffold(navigationShell: navigationShell);
        },
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.home,
                name: AppRoutes.homeName,
                builder: (context, state) => const HomeScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.booking,
                name: AppRoutes.bookingName,
                builder: (context, state) => const ETicketScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.tracker,
                name: AppRoutes.trackerName,
                builder: (context, state) => const TrackerScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.results,
                name: AppRoutes.resultsName,
                builder: (context, state) => const ResultsListScreen(),
              ),
            ],
          ),
        ],
      ),
    ],
    errorBuilder: (context, state) => Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: EmptyState(
          icon: LucideIcons.circleAlert,
          title: 'Halaman Tidak Ditemukan',
          message: 'Rute "${state.uri}" tidak tersedia di MCU-Care.',
          actionLabel: 'Kembali ke Beranda',
          onAction: () => context.go(AppRoutes.home),
        ),
      ),
    ),
  );

  String? _handleRedirect(BuildContext context, GoRouterState state) {
    final initialized =
        facilityProvider.isInitialized && authProvider.isInitialized;
    return computeRedirect(
      location: state.matchedLocation,
      isInitialized: initialized,
      hasFacility: facilityProvider.hasFacility,
      isAuthenticated: authProvider.isAuthenticated,
      uri: state.uri,
    );
  }

  CustomTransitionPage<void> _buildFadeSlidePage({
    required LocalKey key,
    required Widget child,
  }) {
    return CustomTransitionPage<void>(
      key: key,
      child: child,
      transitionDuration: AppSpacing.animNormal,
      reverseTransitionDuration: AppSpacing.animFast,
      transitionsBuilder: (context, animation, secondaryAnimation, child) {
        final curved = CurvedAnimation(
          parent: animation,
          curve: Curves.easeOutCubic,
        );
        return FadeTransition(
          opacity: curved,
          child: SlideTransition(
            position: Tween<Offset>(
              begin: const Offset(0, 0.04),
              end: Offset.zero,
            ).animate(curved),
            child: child,
          ),
        );
      },
    );
  }
}
