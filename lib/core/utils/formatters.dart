import 'package:intl/intl.dart';

/// Memformat tampilan NIK tersamarkan untuk UI menjadi 4 digit depan,
/// dua kelompok titik bulat (`•••• ••••`), dan 4 digit belakang.
///
/// Contoh: `"3279********0004"` -> `"3279 •••• •••• 0004"`.
String formatNikMasked(String nikOrMasked) {
  final compact = nikOrMasked.replaceAll(RegExp(r'\s+'), '');
  if (compact.isEmpty || compact == '-') return nikOrMasked;

  final maskedMatch = RegExp(r'^(\d{4})\*{4,}(\d{4})$').firstMatch(compact);
  if (maskedMatch != null) {
    return '${maskedMatch.group(1)} •••• •••• ${maskedMatch.group(2)}';
  }

  final digitsOnly = compact.replaceAll(RegExp(r'\D'), '');
  if (digitsOnly.length == 16) {
    return '${digitsOnly.substring(0, 4)} •••• •••• ${digitsOnly.substring(12)}';
  }

  return nikOrMasked;
}

/// Memformat tampilan nomor WhatsApp/telepon pasien secara tersamarkan untuk UI
/// menjadi format `"+62 812 •••• 3456"`.
///
/// Dipakai di seluruh tampilan nomor pasien kecuali formulir pendaftaran.
String formatPhoneMasked(String phone) {
  final trimmed = phone.trim();
  if (trimmed.isEmpty || trimmed == '-') return phone;

  final digits = trimmed.replaceAll(RegExp(r'\D'), '');
  String national;
  if (digits.startsWith('62') && digits.length >= 9) {
    national = digits.substring(2);
  } else if (digits.startsWith('0') && digits.length >= 8) {
    national = digits.substring(1);
  } else if (digits.startsWith('8') && digits.length >= 7) {
    national = digits;
  } else {
    return phone;
  }

  if (national.length < 7) return '+62 $national';
  final prefix = national.substring(0, 3);
  final suffix = national.substring(national.length - 4);
  return '+62 $prefix •••• $suffix';
}

/// Utilitas formatting lokal Indonesia (`id_ID`) berbasis `intl`.
class AppFormatters {
  const AppFormatters._();

  static final NumberFormat _idrFormat = NumberFormat.currency(
    locale: 'id_ID',
    symbol: 'Rp ',
    decimalDigits: 0,
  );

  static String rupiah(num amount) => _idrFormat.format(amount);

  /// Nama hari singkat lokal Indonesia dari [DateTime] (misal: `Sel` untuk Selasa).
  static String dayShort(DateTime date) =>
      DateFormat('E', 'id_ID').format(date);

  /// Tanggal & bulan singkat lokal Indonesia (misal: `24 Nov`).
  static String dateDayMonth(DateTime date) =>
      DateFormat('d MMM', 'id_ID').format(date);

  static String dateFull(DateTime date) =>
      DateFormat('EEEE, d MMMM yyyy', 'id_ID').format(date);

  /// Hari, tanggal lengkap, dan jam lokal Indonesia (misal: `Senin, 23 November 2026, 20:30 WIB`).
  static String dateFullWithTime(DateTime date) =>
      '${DateFormat('EEEE, d MMMM yyyy, HH:mm', 'id_ID').format(date)} WIB';

  static String dateShort(DateTime date) =>
      DateFormat('d MMM yyyy', 'id_ID').format(date);

  static String dateTimeShort(DateTime date) =>
      '${DateFormat('d MMM, HH:mm', 'id_ID').format(date)} WIB';

  static String time24(DateTime date) =>
      '${DateFormat('HH:mm', 'id_ID').format(date)} WIB';

  /// Menampilkan 4 digit awal dan 4 digit terakhir NIK (`3279********0004`).
  static String maskNik(String nik) {
    final clean = nik.replaceAll(RegExp(r'\D'), '');
    if (clean.length != 16) return nik;
    return '${clean.substring(0, 4)}********${clean.substring(12)}';
  }
}
