import 'dart:js_interop';

import 'package:web/web.dart' as web;

import 'ios_install_detector_rules.dart';

extension type _AppleNavigator(JSObject _) implements JSObject {
  external bool? get standalone;
  external int? get maxTouchPoints;
}

bool isIosSafariInstallEligibleImpl() {
  try {
    final nav = web.window.navigator;
    final appleNav = nav as _AppleNavigator;
    final isStandaloneMedia =
        web.window.matchMedia('(display-mode: standalone)').matches;
    final isNavigatorStandalone = appleNav.standalone ?? false;

    return isIosSafariBrowser(
      userAgent: nav.userAgent,
      maxTouchPoints: appleNav.maxTouchPoints ?? 0,
      isStandalone: isStandaloneMedia || isNavigatorStandalone,
    );
  } catch (_) {
    return false;
  }
}
