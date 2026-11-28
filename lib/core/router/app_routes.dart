/// Definisi terpusat seluruh path dan route name untuk GoRouter.
class AppRoutes {
  const AppRoutes._();

  // Bootstrap & Clinic Selection
  static const String root = '/';
  static const String splash = '/splash';
  static const String selectClinic = '/select-clinic';
  static const String clinicLinkPrefix = '/k/';
  static const String clinicLinkPath = '/k/:code';

  // Auth Flow (Tahap F1)
  static const String login = '/login';
  static const String register = '/register';
  static const String otp = '/otp';
  static const String forgotPin = '/forgot-pin';
  static const String resetPin = '/reset-pin';
  static const String terms = '/terms';
  static const String privacy = '/privacy';

  // Debug-Only Tools & Component Gallery
  static const String devGallery = '/dev/gallery';
  static const String devTools = '/dev/tools';

  // Demo Mode Only (DEMO_MODE=true)
  static const String demoTools = '/demo-tools';

  // Main Shell Tabs (4 Tab Utama)
  static const String home = '/home';
  static const String booking = '/booking';
  static const String tracker = '/tracker';
  static const String results = '/results';

  // Tahap F2b Top-Level Routes (di luar shell navigasi bawah)
  static const String packages = '/packages';
  static const String packageDetailPath = '/packages/:id';
  static const String bookingFormPath = '/booking/:packageId';
  static const String bookingSuccessPath = '/booking/success/:bookingId';
  static const String notifications = '/notifications';
  static const String resultDetailPath = '/results/:bookingId';

  // Tahap F6 Top-Level Routes (di luar shell navigasi bawah)
  static const String profile = '/profile';
  static const String changePin = '/profile/change-pin';
  static const String deleteAccount = '/profile/delete-account';

  // Helper pembangun lokasi path
  static String clinicLinkLocation(String code) => '/k/$code';
  static String packageDetailLocation(String id) => '/packages/$id';
  static String bookingFormLocation(String packageId) => '/booking/$packageId';
  static String bookingSuccessLocation(String bookingId) =>
      '/booking/success/$bookingId';
  static String resultDetailLocation(String bookingId) => '/results/$bookingId';

  // Route Names
  static const String splashName = 'splash';
  static const String selectClinicName = 'select-clinic';
  static const String clinicLinkName = 'clinic-link';
  static const String loginName = 'login';
  static const String registerName = 'register';
  static const String otpName = 'otp';
  static const String forgotPinName = 'forgot-pin';
  static const String resetPinName = 'reset-pin';
  static const String termsName = 'terms';
  static const String privacyName = 'privacy';
  static const String devGalleryName = 'dev-gallery';
  static const String devToolsName = 'dev-tools';
  static const String demoToolsName = 'demo-tools';
  static const String homeName = 'home';
  static const String packagesName = 'packages';
  static const String packageDetailName = 'package-detail';
  static const String bookingName = 'booking';
  static const String bookingFormName = 'booking-form';
  static const String bookingSuccessName = 'booking-success';
  static const String notificationsName = 'notifications';
  static const String trackerName = 'tracker';
  static const String resultsName = 'results';
  static const String resultDetailName = 'result-detail';
  static const String profileName = 'profile';
  static const String changePinName = 'change-pin';
  static const String deleteAccountName = 'delete-account';
}
