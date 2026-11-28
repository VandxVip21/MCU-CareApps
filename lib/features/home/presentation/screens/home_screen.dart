import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../../core/constants/app_radius.dart';
import '../../../../core/constants/app_spacing.dart';
import '../../../../core/router/app_routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_chip.dart';
import '../../../../core/widgets/app_search_field.dart';
import '../../../../core/widgets/booking_code_chip.dart';
import '../../../../core/widgets/category_tile.dart';
import '../../../../core/widgets/empty_state.dart';
import '../../../../core/widgets/error_state.dart';
import '../../../../core/widgets/initials_avatar.dart';
import '../../../../core/widgets/package_card.dart';
import '../../../../core/widgets/section_header.dart';
import '../../../../core/widgets/skeleton_box.dart';
import '../../../../core/widgets/status_badge.dart';
import '../../../auth/providers/auth_provider.dart';
import '../../../booking/models/booking_models.dart';
import '../../../booking/providers/booking_provider.dart';
import '../../../clinic/providers/facility_provider.dart';
import '../../../tracker/models/booking_station.dart';
import '../../models/mcu_package.dart';
import '../../providers/notification_provider.dart';
import '../../providers/package_provider.dart';

/// Beranda utama MCU-Care: sapaan pasien, pencarian & filter, booking aktif,
/// kategori paket, dan daftar paket populer.
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  late final TextEditingController _searchController;

  @override
  void initState() {
    super.initState();
    _searchController = TextEditingController();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final pkgProvider = context.read<PackageProvider>();
      _searchController.text = pkgProvider.searchQuery;
      _loadData();
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadData() async {
    final facilityId =
        context.read<FacilityProvider>().activeFacility?.id ?? '';
    final patientId = context.read<AuthProvider>().currentPatient?.id ?? '';

    final pkgProvider = context.read<PackageProvider>();
    final bookingProvider = context.read<BookingProvider>();
    final notificationProvider = context.read<NotificationProvider>();

    await Future.wait([
      pkgProvider.loadPackages(facilityId),
      if (patientId.isNotEmpty)
        bookingProvider.loadActiveBooking(
          facilityId: facilityId,
          patientId: patientId,
        ),
      if (patientId.isNotEmpty)
        notificationProvider.loadNotifications(
          facilityId: facilityId,
          patientId: patientId,
        ),
    ]);
  }

  void _showFilterSheet() {
    final pkgProvider = context.read<PackageProvider>();
    PackageCategory? tempCategory = pkgProvider.selectedCategory;
    PackageSortOrder tempSort = pkgProvider.sortOrder;

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(AppRadius.xl),
        ),
      ),
      builder: (sheetContext) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            return SafeArea(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.screenHorizontal,
                  AppSpacing.lg,
                  AppSpacing.screenHorizontal,
                  AppSpacing.xl,
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Filter & Urutkan', style: AppTypography.title()),
                    const SizedBox(height: AppSpacing.md),
                    Text(
                      'Kategori Paket',
                      style: AppTypography.label(fontWeight: FontWeight.w600),
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Wrap(
                      spacing: AppSpacing.xs,
                      runSpacing: AppSpacing.xs,
                      children: [
                        AppChip(
                          label: 'Semua',
                          isSelected: tempCategory == null,
                          onTap: () => setModalState(() => tempCategory = null),
                        ),
                        ...PackageCategory.values.map(
                          (cat) => AppChip(
                            label: cat.label,
                            isSelected: tempCategory == cat,
                            onTap: () =>
                                setModalState(() => tempCategory = cat),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    Text(
                      'Urutkan Harga',
                      style: AppTypography.label(fontWeight: FontWeight.w600),
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Wrap(
                      spacing: AppSpacing.xs,
                      runSpacing: AppSpacing.xs,
                      children: PackageSortOrder.values.map(
                        (order) => AppChip(
                          label: order.label,
                          isSelected: tempSort == order,
                          onTap: () => setModalState(() => tempSort = order),
                        ),
                      ).toList(),
                    ),
                    const SizedBox(height: AppSpacing.xl),
                    Row(
                      children: [
                        Expanded(
                          child: AppButton(
                            label: 'Reset',
                            variant: AppButtonVariant.outline,
                            onPressed: () {
                              pkgProvider.applyFilters(
                                category: null,
                                sortOrder: PackageSortOrder.defaultOrder,
                              );
                              Navigator.of(sheetContext).pop();
                            },
                          ),
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        Expanded(
                          child: AppButton(
                            label: 'Terapkan',
                            onPressed: () {
                              pkgProvider.applyFilters(
                                category: tempCategory,
                                sortOrder: tempSort,
                              );
                              Navigator.of(sheetContext).pop();
                            },
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final primary = Theme.of(context).colorScheme.primary;
    final patient = context.watch<AuthProvider>().currentPatient;
    final pkgProvider = context.watch<PackageProvider>();
    final bookingProvider = context.watch<BookingProvider>();
    final notificationProvider = context.watch<NotificationProvider>();

    final fullName = patient?.name ?? 'Pasien';
    final firstName = patient?.firstName ?? 'Pasien';
    final activeBooking = bookingProvider.activeBooking;
    final packages = pkgProvider.homePackages;
    final isFiltering =
        pkgProvider.searchQuery.trim().isNotEmpty || pkgProvider.hasActiveFilter;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: RefreshIndicator(
          color: primary,
          onRefresh: _loadData,
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.screenHorizontal,
              AppSpacing.md,
              AppSpacing.screenHorizontal,
              AppSpacing.xl,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Baris atas: Avatar inisial (buka profil) + lonceng notifikasi
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Semantics(
                      button: true,
                      label: 'Buka profil $fullName',
                      excludeSemantics: true,
                      child: Material(
                        color: Colors.transparent,
                        child: InkWell(
                          borderRadius: AppRadius.pillAll,
                          onTap: () => context.push(AppRoutes.profile),
                          child: InitialsAvatar(name: fullName),
                        ),
                      ),
                    ),
                    Stack(
                      clipBehavior: Clip.none,
                      children: [
                        SizedBox(
                          width: AppSpacing.minTapTarget,
                          height: AppSpacing.minTapTarget,
                          child: IconButton(
                            tooltip: 'Notifikasi',
                            onPressed: () =>
                                context.push(AppRoutes.notifications),
                            icon: const Icon(
                              LucideIcons.bell,
                              size: AppSpacing.xl,
                              color: AppColors.textPrimary,
                            ),
                          ),
                        ),
                        if (notificationProvider.unreadCount > 0)
                          Positioned(
                            right: 10,
                            top: 10,
                            child: IgnorePointer(
                              child: Container(
                                width: 10,
                                height: 10,
                                decoration: BoxDecoration(
                                  color: primary,
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color: AppColors.background,
                                    width: 1.5,
                                  ),
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.xs),

                // Sapaan: "Halo, {nama depan}" tanpa spasi sebelum koma, warna textSecondary
                Text.rich(
                  TextSpan(
                    children: [
                      TextSpan(
                        text: 'Halo, ',
                        style: AppTypography.greeting(
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      TextSpan(
                        text: firstName,
                        style: AppTypography.greeting(
                          fontWeight: FontWeight.w400,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),

                // Kolom pencarian + tombol filter
                Row(
                  children: [
                    Expanded(
                      child: AppSearchField(
                        controller: _searchController,
                        hintText: 'Cari paket MCU...',
                        onChanged: (value) {
                          pkgProvider.setSearchQuery(value);
                          setState(() {});
                        },
                        onClear: () {
                          pkgProvider.setSearchQuery('');
                          setState(() {});
                        },
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Stack(
                      clipBehavior: Clip.none,
                      children: [
                        SizedBox(
                          width: AppSpacing.minTapTarget,
                          height: AppSpacing.minTapTarget,
                          child: IconButton(
                            tooltip: 'Filter paket',
                            onPressed: _showFilterSheet,
                            icon: Icon(
                              LucideIcons.slidersHorizontal,
                              size: AppSpacing.xl,
                              color: pkgProvider.hasActiveFilter
                                  ? primary
                                  : AppColors.textPrimary,
                            ),
                          ),
                        ),
                        if (pkgProvider.hasActiveFilter)
                          Positioned(
                            right: 8,
                            top: 8,
                            child: IgnorePointer(
                              child: Container(
                                width: 8,
                                height: 8,
                                decoration: BoxDecoration(
                                  color: primary,
                                  shape: BoxShape.circle,
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ],
                ),

                // Kartu Booking Aktif atau Hasil Siap (tampil bila ada booking aktif / hasil belum dibuka)
                if (activeBooking != null) ...[
                  const SizedBox(height: AppSpacing.lg),
                  _ActiveBookingCard(
                    booking: activeBooking,
                    currentStation: bookingProvider.currentTrackerStation,
                    onViewTicket: () => context.go(AppRoutes.booking),
                    onViewTracker: () => context.go(AppRoutes.tracker),
                    onViewResult: () => context.push(
                      AppRoutes.resultDetailLocation(activeBooking.id),
                    ),
                  ),
                ],
                const SizedBox(height: AppSpacing.xl),

                // Bagian Kategori (Grid 4 kolom x 2 baris rapi tanpa terpotong)
                SectionHeader(
                  title: 'Kategori',
                  actionLabel: 'Lihat semua',
                  onActionTap: () => context.push(AppRoutes.packages),
                ),
                const SizedBox(height: AppSpacing.md),
                _CategoryGrid(
                  selectedCategory: pkgProvider.selectedCategory,
                  onSelectCategory: (cat) => context.push(
                    '${AppRoutes.packages}?category=${cat.slug}',
                  ),
                ),
                const SizedBox(height: AppSpacing.xl),

                // Bagian Paket Populer / Hasil Pencarian
                SectionHeader(
                  title: isFiltering ? 'Hasil Pencarian' : 'Paket Populer',
                  actionLabel: isFiltering ? 'Reset' : null,
                  onActionTap: isFiltering
                      ? () {
                          _searchController.clear();
                          pkgProvider.clearFilters();
                          setState(() {});
                        }
                      : null,
                ),
                const SizedBox(height: AppSpacing.md),
                _buildPackageList(pkgProvider, packages, isFiltering),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildPackageList(
    PackageProvider pkgProvider,
    List<McuPackage> packages,
    bool isFiltering,
  ) {
    if (pkgProvider.isLoading && pkgProvider.packages.isEmpty) {
      return const Column(
        children: [
          SkeletonBox(height: 112),
          SizedBox(height: AppSpacing.md),
          SkeletonBox(height: 112),
          SizedBox(height: AppSpacing.md),
          SkeletonBox(height: 112),
        ],
      );
    }

    if (pkgProvider.errorMessage != null) {
      return ErrorState(
        message: pkgProvider.errorMessage!,
        onRetry: _loadData,
      );
    }

    if (packages.isEmpty) {
      return EmptyState(
        icon: LucideIcons.searchX,
        title: 'Paket Tidak Ditemukan',
        message: isFiltering
            ? 'Tidak ada paket yang cocok dengan pencarian atau filter Anda.'
            : 'Belum ada paket Medical Check-Up yang tersedia di klinik ini.',
        actionLabel: isFiltering ? 'Reset Filter' : null,
        onAction: isFiltering
            ? () {
                _searchController.clear();
                pkgProvider.clearFilters();
                setState(() {});
              }
            : null,
      );
    }

    return Column(
      children: List.generate(packages.length, (index) {
        final pkg = packages[index];
        final isLast = index == packages.length - 1;
        return Padding(
          padding: EdgeInsets.only(bottom: isLast ? 0 : AppSpacing.md),
          child: PackageCard(
            name: pkg.name,
            subtitle: pkg.subtitle,
            durationLabel: pkg.durationLabel,
            priceLabel: AppFormatters.rupiah(pkg.price),
            originalPriceLabel: pkg.originalPrice != null
                ? AppFormatters.rupiah(pkg.originalPrice!)
                : null,
            icon: pkg.icon,
            onTap: () =>
                context.push(AppRoutes.packageDetailLocation(pkg.id)),
          ),
        );
      }),
    );
  }
}

class _ActiveBookingCard extends StatelessWidget {
  const _ActiveBookingCard({
    required this.booking,
    this.currentStation,
    required this.onViewTicket,
    required this.onViewTracker,
    required this.onViewResult,
  });

  final BookingRecord booking;
  final BookingStation? currentStation;
  final VoidCallback onViewTicket;
  final VoidCallback onViewTracker;
  final VoidCallback onViewResult;

  bool get _isTrackingActive =>
      booking.status == BookingStatus.checkedIn ||
      booking.status == BookingStatus.inProgress;

  bool get _isPublishedResult => booking.status == BookingStatus.published;

  @override
  Widget build(BuildContext context) {
    final primary = Theme.of(context).colorScheme.primary;
    final VoidCallback actionCallback = _isPublishedResult
        ? onViewResult
        : (_isTrackingActive ? onViewTracker : onViewTicket);
    final String actionLabel = _isPublishedResult
        ? 'Lihat Hasil'
        : (_isTrackingActive ? 'Lihat Tracker' : 'Lihat E-Tiket');
    final String cardTitle = _isPublishedResult
        ? 'Hasil MCU Anda sudah siap'
        : 'Booking Aktif';

    return Semantics(
      container: true,
      child: Material(
        color: AppColors.surface,
        borderRadius: AppRadius.xlAll,
        child: InkWell(
          borderRadius: AppRadius.xlAll,
          onTap: actionCallback,
          child: Container(
            width: double.infinity,
            padding: AppSpacing.cardPadding,
            decoration: BoxDecoration(
              borderRadius: AppRadius.xlAll,
              border: Border.all(
                color: (_isPublishedResult ? AppColors.success : primary)
                    .withValues(alpha: 0.25),
                width: 1,
              ),
              boxShadow: AppSpacing.floatingCardShadow,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(cardTitle, style: AppTypography.title()),
                    ),
                    const SizedBox(width: AppSpacing.xs),
                    StatusBadge.fromBookingStatus(booking.status),
                  ],
                ),
                const SizedBox(height: AppSpacing.xxs),
                BookingCodeChip(code: booking.bookingCode),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  booking.packageName,
                  style: AppTypography.body(fontWeight: FontWeight.w700),
                ),
                if (_isTrackingActive && currentStation != null) ...[
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    'Sekarang: ${currentStation!.stationName} (${currentStation!.room})',
                    style: AppTypography.caption(
                      color: primary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
                const SizedBox(height: AppSpacing.xs),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Tanggal',
                        style: AppTypography.caption(
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ),
                    Text(
                      AppFormatters.dateFull(booking.date),
                      style: AppTypography.caption(
                        color: AppColors.textPrimary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.xxs),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Sesi',
                        style: AppTypography.caption(
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ),
                    Text(
                      booking.sessionLabel,
                      style: AppTypography.number(
                        fontSize: 12,
                        color: AppColors.textPrimary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.md),
                AppButton(
                  label: actionLabel,
                  variant: _isPublishedResult
                      ? AppButtonVariant.primary
                      : AppButtonVariant.outline,
                  onPressed: actionCallback,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _CategoryGrid extends StatelessWidget {
  const _CategoryGrid({
    required this.selectedCategory,
    required this.onSelectCategory,
  });

  static const int _columns = 4;
  static const double _gap = 10;

  final PackageCategory? selectedCategory;
  final ValueChanged<PackageCategory> onSelectCategory;

  @override
  Widget build(BuildContext context) {
    const categories = PackageCategory.values;
    final rowCount = (categories.length + _columns - 1) ~/ _columns;

    return Column(
      children: List.generate(rowCount, (rowIndex) {
        final start = rowIndex * _columns;
        return Padding(
          padding: EdgeInsets.only(bottom: rowIndex == rowCount - 1 ? 0 : _gap),
          child: Row(
            children: List.generate(_columns, (colIndex) {
              final itemIndex = start + colIndex;
              final isLastCol = colIndex == _columns - 1;
              if (itemIndex >= categories.length) {
                return Expanded(
                  child: Padding(
                    padding: EdgeInsets.only(right: isLastCol ? 0 : _gap),
                    child: const SizedBox.shrink(),
                  ),
                );
              }
              final cat = categories[itemIndex];
              return Expanded(
                child: Padding(
                  padding: EdgeInsets.only(right: isLastCol ? 0 : _gap),
                  child: CategoryTile(
                    label: cat.label,
                    icon: cat.icon,
                    expand: true,
                    isSelected: selectedCategory == cat,
                    onTap: () => onSelectCategory(cat),
                  ),
                ),
              );
            }),
          ),
        );
      }),
    );
  }
}
