import 'ios_install_detector_stub.dart'
    if (dart.library.js_interop) 'ios_install_detector_web.dart' as impl;

/// Mengembalikan `true` hanya bila aplikasi berjalan di Web pada browser Safari iOS
/// dan belum terpasang ke Layar Utama (bukan mode standalone).
bool isIosSafariInstallEligible() => impl.isIosSafariInstallEligibleImpl();
