import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'core/config/app_branding.dart';
import 'core/config/app_config.dart';
import 'core/network/api_client.dart';
import 'core/router/app_router.dart';
import 'core/router/app_routes.dart';
import 'core/theme/app_theme.dart';
import 'core/utils/app_clock.dart';
import 'core/utils/url_strategy_helper.dart';
import 'core/widgets/responsive_mobile_frame.dart';
import 'features/auth/data/api_auth_repository.dart';
import 'features/auth/data/auth_repository.dart';
import 'features/auth/data/mock_auth_repository.dart';
import 'features/auth/providers/auth_provider.dart';
import 'features/booking/data/api_booking_repository.dart';
import 'features/booking/data/booking_repository.dart';
import 'features/booking/data/mock_booking_repository.dart';
import 'features/booking/providers/booking_provider.dart';
import 'features/clinic/data/api_facility_repository.dart';
import 'features/clinic/data/facility_repository.dart';
import 'features/clinic/data/mock_facility_repository.dart';
import 'features/clinic/providers/facility_provider.dart';
import 'features/home/data/api_notification_repository.dart';
import 'features/home/data/api_package_repository.dart';
import 'features/home/data/mock_notification_repository.dart';
import 'features/home/data/mock_package_repository.dart';
import 'features/home/data/notification_repository.dart';
import 'features/home/data/package_repository.dart';
import 'features/home/providers/notification_provider.dart';
import 'features/home/providers/package_provider.dart';
import 'features/profile/utils/app_version_reader.dart';
import 'features/profile/utils/contact_launcher.dart';
import 'features/results/data/api_result_repository.dart';
import 'features/results/data/mock_result_document_repository.dart';
import 'features/results/data/mock_result_repository.dart';
import 'features/results/data/result_document_repository.dart';
import 'features/results/data/result_repository.dart';
import 'features/results/providers/result_provider.dart';
import 'features/results/utils/pdf_sharer.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  configureAppUrlStrategy();

  await initializeDateFormatting('id_ID');

  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
  ]);

  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.dark,
      statusBarBrightness: Brightness.light,
    ),
  );

  runApp(const McuCareApp());
}

class McuCareApp extends StatefulWidget {
  const McuCareApp({
    super.key,
    this.facilityRepository,
    this.authRepository,
    this.packageRepository,
    this.bookingRepository,
    this.notificationRepository,
    this.resultRepository,
    this.resultDocumentRepository,
    this.pdfSharer,
    this.contactLauncher,
    this.appVersionReader,
    this.clock,
    this.initialLocation,
    this.demoMode,
  });

  final FacilityRepository? facilityRepository;
  final AuthRepository? authRepository;
  final PackageRepository? packageRepository;
  final BookingRepository? bookingRepository;
  final NotificationRepository? notificationRepository;
  final ResultRepository? resultRepository;
  final ResultDocumentRepository? resultDocumentRepository;
  final PdfSharer? pdfSharer;
  final ContactLauncher? contactLauncher;
  final AppVersionReader? appVersionReader;
  final AppClock? clock;
  final String? initialLocation;
  final bool? demoMode;

  static const String _envInitialRoute = String.fromEnvironment(
    'INITIAL_ROUTE',
    defaultValue: '',
  );

  @override
  State<McuCareApp> createState() => _McuCareAppState();
}

class _McuCareAppState extends State<McuCareApp> {
  late final AppClock _clock;
  late final ApiClient _apiClient;
  late final FacilityRepository _facilityRepository;
  late final AuthRepository _authRepository;
  late final PackageRepository _packageRepository;
  late final BookingRepository _bookingRepository;
  late final NotificationRepository _notificationRepository;
  late final ResultRepository _resultRepository;
  late final ResultDocumentRepository _resultDocumentRepository;
  late final PdfSharer _pdfSharer;
  late final ContactLauncher _contactLauncher;
  late final AppVersionReader _appVersionReader;
  late final FacilityProvider _facilityProvider;
  late final AuthProvider _authProvider;
  late final PackageProvider _packageProvider;
  late final NotificationProvider _notificationProvider;
  late final BookingProvider _bookingProvider;
  late final ResultProvider _resultProvider;
  late final AppRouter _appRouter;

  @override
  void initState() {
    super.initState();
    final useMock =
        (widget.demoMode ?? AppConfig.isDemoMode) || AppConfig.useMockData;
    _clock = widget.clock ?? systemClock;
    _apiClient = ApiClient();
    _facilityRepository = widget.facilityRepository ??
        (useMock
            ? MockFacilityRepository()
            : ApiFacilityRepository(apiClient: _apiClient));
    _authRepository = widget.authRepository ??
        (useMock
            ? MockAuthRepository(clock: _clock)
            : ApiAuthRepository(apiClient: _apiClient));
    _packageRepository = widget.packageRepository ??
        (useMock
            ? MockPackageRepository()
            : ApiPackageRepository(apiClient: _apiClient));
    _bookingRepository = widget.bookingRepository ??
        (useMock
            ? MockBookingRepository(clock: _clock)
            : ApiBookingRepository(apiClient: _apiClient));
    _notificationRepository = widget.notificationRepository ??
        (useMock
            ? MockNotificationRepository(clock: _clock)
            : ApiNotificationRepository(apiClient: _apiClient));
    _resultRepository = widget.resultRepository ??
        (useMock
            ? MockResultRepository(bookingRepository: _bookingRepository)
            : ApiResultRepository(apiClient: _apiClient));

    _facilityProvider = FacilityProvider(repository: _facilityRepository);
    _authProvider = AuthProvider(repository: _authRepository);
    _packageProvider = PackageProvider(repository: _packageRepository);
    _notificationProvider = NotificationProvider(
      repository: _notificationRepository,
    );
    _bookingProvider = BookingProvider(
      repository: _bookingRepository,
      notificationRepository: _notificationRepository,
      onAddNotification: _notificationProvider.addLocalNotification,
    );
    _resultProvider = ResultProvider(repository: _resultRepository);
    _resultDocumentRepository = widget.resultDocumentRepository ??
        MockResultDocumentRepository(
          resultRepository: _resultRepository,
          getActiveFacility: () => _facilityProvider.activeFacility,
          getCurrentPatient: () => _authProvider.currentPatient,
          useMockData: useMock,
        );
    _pdfSharer = widget.pdfSharer ?? const PrintingPdfSharer();
    _contactLauncher = widget.contactLauncher ?? const UrlContactLauncher();
    _appVersionReader =
        widget.appVersionReader ?? const PackageInfoVersionReader();

    final resolvedInitial = widget.initialLocation ??
        (kDebugMode && McuCareApp._envInitialRoute.isNotEmpty
            ? McuCareApp._envInitialRoute
            : AppRoutes.splash);
    _appRouter = AppRouter(
      facilityProvider: _facilityProvider,
      authProvider: _authProvider,
      initialLocation: resolvedInitial,
      demoMode: widget.demoMode,
    );
  }

  @override
  void dispose() {
    _appRouter.router.dispose();
    _resultProvider.dispose();
    _bookingProvider.dispose();
    _notificationProvider.dispose();
    _packageProvider.dispose();
    _authProvider.dispose();
    _facilityProvider.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        Provider<AppClock>.value(value: _clock),
        Provider<ApiClient>.value(value: _apiClient),
        Provider<FacilityRepository>.value(value: _facilityRepository),
        Provider<AuthRepository>.value(value: _authRepository),
        Provider<PackageRepository>.value(value: _packageRepository),
        Provider<BookingRepository>.value(value: _bookingRepository),
        Provider<NotificationRepository>.value(value: _notificationRepository),
        Provider<ResultRepository>.value(value: _resultRepository),
        Provider<ResultDocumentRepository>.value(
          value: _resultDocumentRepository,
        ),
        Provider<PdfSharer>.value(value: _pdfSharer),
        Provider<ContactLauncher>.value(value: _contactLauncher),
        Provider<AppVersionReader>.value(value: _appVersionReader),
        ChangeNotifierProvider<FacilityProvider>.value(
          value: _facilityProvider,
        ),
        ChangeNotifierProvider<AuthProvider>.value(value: _authProvider),
        ChangeNotifierProvider<PackageProvider>.value(value: _packageProvider),
        ChangeNotifierProvider<NotificationProvider>.value(
          value: _notificationProvider,
        ),
        ChangeNotifierProvider<BookingProvider>.value(value: _bookingProvider),
        ChangeNotifierProvider<ResultProvider>.value(value: _resultProvider),
      ],
      child: Consumer<FacilityProvider>(
        builder: (context, facilityProvider, _) {
          return MaterialApp.router(
            title: AppBranding.appName,
            debugShowCheckedModeBanner: false,
            theme: AppTheme.fromFacility(facilityProvider.primaryColor),
            routerConfig: _appRouter.router,
            builder: (context, child) {
              final content = child ?? const SizedBox.shrink();
              return kIsWeb
                  ? ResponsiveMobileFrame(child: content)
                  : content;
            },
            locale: const Locale('id', 'ID'),
            supportedLocales: const [
              Locale('id', 'ID'),
              Locale('en', 'US'),
            ],
            localizationsDelegates: GlobalMaterialLocalizations.delegates,
          );
        },
      ),
    );
  }
}
