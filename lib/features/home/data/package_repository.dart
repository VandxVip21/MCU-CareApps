import '../models/mcu_package.dart';

/// Kontrak repository katalog paket MCU.
abstract class PackageRepository {
  Future<List<McuPackage>> getPackages({required String facilityId});

  Future<McuPackage?> getPackageById({
    required String facilityId,
    required String packageId,
  });

  /// Mengambil daftar persiapan sebelum datang untuk [packageId].
  Future<List<PreparationItem>> getPreparation(String packageId);

  /// Opsional untuk alat debug `/dev/tools`: menyimulasikan kegagalan muat paket.
  void setSimulateError(bool enabled);

  bool get isSimulatingError;
}
