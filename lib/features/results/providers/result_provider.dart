import 'package:flutter/foundation.dart';

import '../data/result_repository.dart';
import '../models/result_models.dart';

/// State management daftar ringkasan & detail hasil MCU (hanya di memori selama sesi).
class ResultProvider extends ChangeNotifier {
  ResultProvider({required this.repository});

  final ResultRepository repository;

  List<ResultSummary> _summaries = const [];
  bool _isLoadingSummaries = false;
  String? _summariesError;

  List<ResultSummary> get summaries => _summaries;
  bool get isLoadingSummaries => _isLoadingSummaries;
  String? get summariesError => _summariesError;

  Future<void> loadSummaries({
    required String facilityId,
    required String patientId,
  }) async {
    _isLoadingSummaries = true;
    _summariesError = null;
    notifyListeners();

    try {
      _summaries = await repository.listPublishedSummaries(
        facilityId: facilityId,
        patientId: patientId,
      );
    } catch (e) {
      _summariesError = e.toString().replaceFirst('Exception: ', '');
    } finally {
      _isLoadingSummaries = false;
      notifyListeners();
    }
  }

  /// Mengambil paket hasil `published` untuk [bookingId] di memori saja.
  Future<ResultBundle?> getPublishedResult({
    required String bookingId,
    required String patientId,
  }) {
    return repository.getPublishedResult(
      bookingId: bookingId,
      patientId: patientId,
    );
  }

  void clearInMemory() {
    _summaries = const [];
    _summariesError = null;
    notifyListeners();
  }
}
