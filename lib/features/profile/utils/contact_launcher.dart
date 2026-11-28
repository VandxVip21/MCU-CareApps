import 'package:url_launcher/url_launcher.dart';

/// Antarmuka kecil untuk membuka tautan eksternal (`tel:`, `https://wa.me/...`)
/// agar mudah diganti saat pengujian widget.
abstract class ContactLauncher {
  Future<bool> launchExternal(Uri uri);
}

/// Implementasi default [ContactLauncher] berbasis paket `url_launcher`.
class UrlContactLauncher implements ContactLauncher {
  const UrlContactLauncher();

  @override
  Future<bool> launchExternal(Uri uri) async {
    try {
      return await launchUrl(uri, mode: LaunchMode.externalApplication);
    } catch (_) {
      return false;
    }
  }
}

/// Utilitas pembangun URI telepon (`tel:`) dan WhatsApp (`https://wa.me/...`)
/// dari nomor kontak CS klinik.
Uri buildPhoneCallUri(String phone) {
  final cleaned = phone.replaceAll(RegExp(r'[^\d+]'), '');
  return Uri(scheme: 'tel', path: cleaned);
}

Uri buildWhatsAppUri(String phone) {
  final digits = phone.replaceAll(RegExp(r'\D'), '');
  String international;
  if (digits.startsWith('62')) {
    international = digits;
  } else if (digits.startsWith('0')) {
    international = '62${digits.substring(1)}';
  } else if (digits.startsWith('8')) {
    international = '62$digits';
  } else {
    international = digits;
  }
  return Uri.parse('https://wa.me/$international');
}
