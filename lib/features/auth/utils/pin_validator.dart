import '../../../core/utils/formatters.dart';

/// Validator PIN 6 digit angka & utilitas normalisasi/masking nomor WhatsApp.
class PinValidator {
  const PinValidator._();

  /// Memvalidasi PIN baru (Daftar & Reset PIN):
  /// - Wajib tepat 6 digit angka
  /// - Tidak boleh semua digit sama (`111111`, `000000`, dst)
  /// - Tidak boleh berurutan naik atau turun (`123456`, `654321`, `012345`, dst)
  static String? validateNewPin(String? value) {
    final pin = (value ?? '').trim();
    if (pin.isEmpty) {
      return 'PIN wajib diisi';
    }
    if (!RegExp(r'^\d{6}$').hasMatch(pin)) {
      return 'PIN harus tepat 6 digit angka';
    }
    if (_isAllSameDigits(pin)) {
      return 'PIN tidak boleh terdiri dari angka yang sama semua';
    }
    if (_isSequential(pin)) {
      return 'PIN tidak boleh berupa urutan angka beruntun';
    }
    return null;
  }

  /// Memvalidasi konfirmasi PIN harus sama dengan PIN utama.
  static String? validateConfirmPin(String? confirm, String originalPin) {
    final value = (confirm ?? '').trim();
    if (value.isEmpty) {
      return 'Konfirmasi PIN wajib diisi';
    }
    if (value != originalPin.trim()) {
      return 'Konfirmasi PIN tidak sama dengan PIN';
    }
    return null;
  }

  /// Memvalidasi input PIN pada layar Masuk (cukup 6 digit angka).
  static String? validateLoginPin(String? value) {
    final pin = (value ?? '').trim();
    if (pin.isEmpty) {
      return 'PIN wajib diisi';
    }
    if (!RegExp(r'^\d{6}$').hasMatch(pin)) {
      return 'PIN terdiri dari 6 digit angka';
    }
    return null;
  }

  static bool _isAllSameDigits(String pin) {
    final first = pin.codeUnitAt(0);
    for (var i = 1; i < pin.length; i++) {
      if (pin.codeUnitAt(i) != first) return false;
    }
    return true;
  }

  static bool _isSequential(String pin) {
    var ascending = true;
    var descending = true;
    for (var i = 1; i < pin.length; i++) {
      final diff = pin.codeUnitAt(i) - pin.codeUnitAt(i - 1);
      if (diff != 1) ascending = false;
      if (diff != -1) descending = false;
    }
    return ascending || descending;
  }

  /// Menyamarkan nomor WhatsApp untuk tampilan UI (`+62 812 •••• 7890`).
  static String maskWhatsapp(String phone) => formatPhoneMasked(phone);
}
