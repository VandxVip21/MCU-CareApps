/// Abstraksi sumber waktu agar perhitungan estimasi mudah diuji dengan waktu tetap.
typedef AppClock = DateTime Function();

/// Implementasi default [AppClock] menggunakan jam sistem lokal.
DateTime systemClock() => DateTime.now();
