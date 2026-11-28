import 'package:material_ui/material_ui.dart';

import '../models/facility.dart';
import 'facility_repository.dart';

/// Implementasi mock [FacilityRepository] untuk pengembangan & pengujian lokal.
class MockFacilityRepository implements FacilityRepository {
  MockFacilityRepository({this.simulatedDelay = const Duration(milliseconds: 250)});

  final Duration simulatedDelay;

  // DATA CONTOH
  static const List<Facility> _facilities = [
    Facility(
      id: 'fac-sentra-01',
      code: 'SENTRA',
      name: 'RS Sentra Medika Nusantara',
      displayName: 'MCU-CARE CLINIC',
      logoUrl: null,
      primaryColor: Color(0xFF0F766E),
      phone: '+62 21-5550-1234',
      address: 'Jl. Kesehatan Raya No. 88, Jakarta Selatan',
      timezone: 'Asia/Jakarta',
      joinCode: 'SENTRA01',
      isActive: true,
    ),
    // DATA CONTOH: klinik nonaktif untuk pengujian validasi status klinik.
    Facility(
      id: 'fac-inactive-02',
      code: 'NONAKTIF',
      name: 'Klinik Contoh Nonaktif',
      displayName: 'KLINIK NONAKTIF',
      logoUrl: null,
      primaryColor: Color(0xFF0F766E),
      phone: '+62 21-5550-9999',
      address: 'Jl. Contoh No. 2, Jakarta',
      timezone: 'Asia/Jakarta',
      joinCode: 'NONAKTIF',
      isActive: false,
    ),
  ];

  @override
  Future<Facility?> findByJoinCode(String joinCode) async {
    if (simulatedDelay > Duration.zero) {
      await Future<void>.delayed(simulatedDelay);
    }
    final normalized = joinCode.trim().toUpperCase();
    for (final facility in _facilities) {
      if (facility.joinCode.toUpperCase() == normalized) {
        return facility;
      }
    }
    return null;
  }
}
