/// Exception kredensial salah generik (tidak membocorkan apakah NIK/WA atau PIN yang salah).
class InvalidCredentialsException implements Exception {
  const InvalidCredentialsException([
    this.message = 'NIK/WhatsApp atau PIN salah',
  ]);

  final String message;

  @override
  String toString() => message;
}

/// Exception ketika akun terkunci selama 15 menit setelah 5 kali PIN salah.
class AccountLockedException implements Exception {
  const AccountLockedException({required this.unlockAt});

  final DateTime unlockAt;

  /// Sisa waktu kunci dalam menit (minimal 1 menit selama masih terkunci).
  int remainingMinutes([DateTime? now]) {
    final current = now ?? DateTime.now();
    final diff = unlockAt.difference(current);
    if (diff.isNegative || diff == Duration.zero) return 0;
    return (diff.inSeconds / 60).ceil();
  }

  String message([DateTime? now]) {
    final minutes = remainingMinutes(now).clamp(1, 15);
    return 'Akun terkunci. Coba lagi dalam $minutes menit.';
  }

  @override
  String toString() => message();
}

/// Exception saat NIK atau Nomor WhatsApp sudah terdaftar di klinik yang sama.
enum DuplicateField { nik, phone }

class DuplicateAccountException implements Exception {
  const DuplicateAccountException({
    required this.field,
    required this.message,
  });

  final DuplicateField field;
  final String message;

  @override
  String toString() => message;
}

/// Exception saat OTP salah atau melebihi batas 5 percobaan.
class InvalidOtpException implements Exception {
  const InvalidOtpException({
    required this.remainingAttempts,
    required this.isMaxAttemptsReached,
    required this.message,
  });

  final int remainingAttempts;
  final bool isMaxAttemptsReached;
  final String message;

  @override
  String toString() => message;
}

/// Exception saat akun tidak ditemukan pada alur Lupa PIN.
class AccountNotFoundException implements Exception {
  const AccountNotFoundException([
    this.message = 'Akun tidak ditemukan pada klinik ini.',
  ]);

  final String message;

  @override
  String toString() => message;
}

/// Exception saat PIN saat ini salah pada alur Ubah PIN atau Hapus Akun.
/// Dihitung menuju batas kunci akun (5 kali gagal -> [AccountLockedException]).
class WrongPinException implements Exception {
  const WrongPinException([
    this.message = 'PIN saat ini salah. Periksa kembali PIN Anda.',
  ]);

  final String message;

  @override
  String toString() => message;
}

/// Exception saat PIN baru sama dengan PIN lama pada alur Ubah PIN.
class SamePinException implements Exception {
  const SamePinException([
    this.message = 'PIN baru tidak boleh sama dengan PIN saat ini.',
  ]);

  final String message;

  @override
  String toString() => message;
}

/// Exception saat PIN baru tidak memenuhi aturan [PinValidator].
class WeakPinException implements Exception {
  const WeakPinException(this.message);

  final String message;

  @override
  String toString() => message;
}

/// Exception saat pasien mencoba menghapus akun sementara masih memiliki
/// booking yang memblokir (`booked`, `checked_in`, `in_progress`, `awaiting_validation`).
class ActiveBookingBlockingDeletionException implements Exception {
  const ActiveBookingBlockingDeletionException([
    this.message = 'Selesaikan atau batalkan booking aktif terlebih dahulu.',
  ]);

  final String message;

  @override
  String toString() => message;
}
