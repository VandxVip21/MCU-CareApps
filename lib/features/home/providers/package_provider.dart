import 'package:flutter/foundation.dart';

import '../data/package_repository.dart';
import '../models/mcu_package.dart';

enum PackageSortOrder {
  defaultOrder('Rekomendasi'),
  lowestPrice('Termurah'),
  highestPrice('Termahal');

  const PackageSortOrder(this.label);

  final String label;
}

/// State management katalog paket MCU (daftar, pencarian lokal, filter, sort).
class PackageProvider extends ChangeNotifier {
  PackageProvider({required this.repository});

  final PackageRepository repository;

  List<McuPackage> _packages = const [];
  bool _isLoading = false;
  String? _errorMessage;
  String _searchQuery = '';
  PackageCategory? _selectedCategory;
  PackageSortOrder _sortOrder = PackageSortOrder.defaultOrder;

  List<McuPackage> get packages => _packages;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  String get searchQuery => _searchQuery;
  PackageCategory? get selectedCategory => _selectedCategory;
  PackageSortOrder get sortOrder => _sortOrder;

  bool get hasActiveFilter =>
      _selectedCategory != null || _sortOrder != PackageSortOrder.defaultOrder;

  /// Daftar paket terfilter berdasarkan query pencarian, kategori, dan urutan harga.
  List<McuPackage> get filteredPackages => _applyFilterAndSort(
        source: _packages,
        query: _searchQuery,
        category: _selectedCategory,
        sort: _sortOrder,
      );

  /// Daftar paket populer untuk Beranda (tetap merespons pencarian & filter).
  List<McuPackage> get homePackages {
    if (_searchQuery.trim().isNotEmpty || hasActiveFilter) {
      return filteredPackages;
    }
    final popular = _packages.where((p) => p.isPopular).toList();
    return popular.isEmpty ? _packages : popular;
  }

  /// Helper untuk halaman Daftar Paket (`/packages?category=`) dengan filter terpisah.
  List<McuPackage> queryPackages({
    String query = '',
    PackageCategory? category,
    PackageSortOrder sort = PackageSortOrder.defaultOrder,
  }) {
    return _applyFilterAndSort(
      source: _packages,
      query: query,
      category: category,
      sort: sort,
    );
  }

  List<McuPackage> _applyFilterAndSort({
    required List<McuPackage> source,
    required String query,
    required PackageCategory? category,
    required PackageSortOrder sort,
  }) {
    final normalizedQuery = query.trim().toLowerCase();
    var result = source.where((pkg) {
      final matchesCategory = category == null || pkg.category == category;
      final matchesQuery = normalizedQuery.isEmpty ||
          pkg.name.toLowerCase().contains(normalizedQuery) ||
          pkg.subtitle.toLowerCase().contains(normalizedQuery);
      return matchesCategory && matchesQuery;
    }).toList();

    switch (sort) {
      case PackageSortOrder.defaultOrder:
        break;
      case PackageSortOrder.lowestPrice:
        result.sort((a, b) => a.price.compareTo(b.price));
        break;
      case PackageSortOrder.highestPrice:
        result.sort((a, b) => b.price.compareTo(a.price));
        break;
    }
    return result;
  }

  Future<void> loadPackages(String facilityId) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      _packages = await repository.getPackages(facilityId: facilityId);
    } catch (e) {
      _errorMessage = e.toString().replaceFirst('Exception: ', '');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<McuPackage?> getPackageById({
    required String facilityId,
    required String packageId,
  }) async {
    for (final pkg in _packages) {
      if (pkg.id == packageId) return pkg;
    }
    return repository.getPackageById(
      facilityId: facilityId,
      packageId: packageId,
    );
  }

  void setSearchQuery(String query) {
    if (_searchQuery == query) return;
    _searchQuery = query;
    notifyListeners();
  }

  void applyFilters({
    PackageCategory? category,
    required PackageSortOrder sortOrder,
  }) {
    _selectedCategory = category;
    _sortOrder = sortOrder;
    notifyListeners();
  }

  void clearFilters() {
    _searchQuery = '';
    _selectedCategory = null;
    _sortOrder = PackageSortOrder.defaultOrder;
    notifyListeners();
  }
}
