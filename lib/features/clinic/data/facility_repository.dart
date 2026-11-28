import '../models/facility.dart';

/// Kontrak repository data klinik/fasilitas kesehatan.
abstract class FacilityRepository {
  Future<Facility?> findByJoinCode(String joinCode);
}
