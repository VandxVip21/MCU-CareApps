/// Aturan murni untuk mendeteksi browser Safari di iOS yang belum terpasang
/// sebagai PWA standalone.
bool isIosSafariBrowser({
  required String userAgent,
  int maxTouchPoints = 0,
  required bool isStandalone,
}) {
  if (isStandalone || userAgent.isEmpty) {
    return false;
  }

  final isIosDevice = RegExp(
        r'iPhone|iPad|iPod',
        caseSensitive: false,
      ).hasMatch(userAgent) ||
      (userAgent.contains('Macintosh') && maxTouchPoints > 1);

  if (!isIosDevice) {
    return false;
  }

  // Abaikan peramban pihak ketiga di iOS (Chrome, Firefox, Edge, Opera, DuckDuckGo)
  final isThirdPartyIosBrowser = RegExp(
    r'CriOS|FxiOS|EdgiOS|OPiOS|DuckDuckGo',
    caseSensitive: false,
  ).hasMatch(userAgent);
  if (isThirdPartyIosBrowser) {
    return false;
  }

  // Safari di iOS menyertakan token Safari dan WebKit
  return userAgent.contains('Safari') && userAgent.contains('AppleWebKit');
}
