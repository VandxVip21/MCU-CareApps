import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/theme/app_colors.dart';
import '../data/facility_repository.dart';
import '../models/facility.dart';

/// Exception saat kode klinik tidak ditemukan atau klinik sedang nonaktif.
class FacilitySelectionException implements Exception {
  const FacilitySelectionException(this.message);

  final String message;

  @override
  String toString() => message;
}

/// State management klinik aktif yang persisten di [SharedPreferences]
/// dengan menyimpan `joinCode`.
class FacilityProvider extends ChangeNotifier {
  FacilityProvider({required this.repository});

  final FacilityRepository repository;

  static const String _joinCodeKey = 'mcu_care_active_facility_join_code';

  Facility? _activeFacility;
  bool _isInitialized = false;
  bool _isLoading = false;
  String? _errorMessage;

  Facility? get activeFacility => _activeFacility;
  bool get hasFacility => _activeFacility != null;
  bool get isInitialized => _isInitialized;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  Color get primaryColor => _activeFacility?.primaryColor ?? AppColors.primary;

  /// Memuat klinik tersimpan dari [SharedPreferences] saat aplikasi dimulai.
  Future<void> loadSaved() async {
    if (_isInitialized) return;
    _isLoading = true;
    notifyListeners();

    try {
      final prefs = await SharedPreferences.getInstance();
      final savedJoinCode = prefs.getString(_joinCodeKey);
      if (savedJoinCode != null && savedJoinCode.isNotEmpty) {
        final facility = await repository.findByJoinCode(savedJoinCode);
        if (facility != null && facility.isActive) {
          _activeFacility = facility;
        } else {
          await prefs.remove(_joinCodeKey);
        }
      }
      _errorMessage = null;
    } catch (_) {
      _errorMessage = 'Gagal memuat data klinik tersimpan.';
    } finally {
      _isLoading = false;
      _isInitialized = true;
      notifyListeners();
    }
  }

  /// Mencari dan mengaktifkan klinik berdasarkan [joinCode].
  ///
  /// Melempar [FacilitySelectionException] bila kode tidak ditemukan atau
  /// klinik dalam status nonaktif.
  Future<Facility> setByCode(String joinCode) async {
    final normalized = joinCode.trim().toUpperCase();
    if (normalized.isEmpty) {
      throw const FacilitySelectionException('Kode klinik wajib diisi.');
    }

    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final facility = await repository.findByJoinCode(normalized);
      if (facility == null) {
        _errorMessage = 'Kode klinik tidak ditemukan.';
        throw FacilitySelectionException(_errorMessage!);
      }
      if (!facility.isActive) {
        _errorMessage = 'Klinik sedang nonaktif. Hubungi loket klinik Anda.';
        throw FacilitySelectionException(_errorMessage!);
      }

      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_joinCodeKey, facility.joinCode);
      _activeFacility = facility;
      _isInitialized = true;
      return facility;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Mengambil pesan galat terakhir lalu mengosongkannya (misal setelah
  /// redirect dari `/k/:code` ke layar Pilih Klinik).
  String? consumeError() {
    final err = _errorMessage;
    _errorMessage = null;
    return err;
  }

  /// Menghapus klinik aktif (misal saat pengguna memilih "Ganti klinik").
  Future<void> clear() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_joinCodeKey);
    _activeFacility = null;
    _errorMessage = null;
    notifyListeners();
  }

  /// Menghapus klinik aktif sambil menyimpan pesan galat untuk ditampilkan
  /// di layar Pilih Klinik (digunakan saat tautan `/k/:code` gagal).
  Future<void> clearWithError(String message) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_joinCodeKey);
    _activeFacility = null;
    _errorMessage = message;
    notifyListeners();
  }
}
