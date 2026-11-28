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
import '../../../../core/widgets/empty_state.dart';
import '../../../../core/widgets/error_state.dart';
import '../../../../core/widgets/section_header.dart';
import '../../../../core/widgets/skeleton_box.dart';
import '../../../../core/widgets/stat_trio.dart';
import '../../../clinic/providers/facility_provider.dart';
import '../../models/mcu_package.dart';
import '../../providers/package_provider.dart';

/// Layar Detail Paket MCU (`/packages/:id`, di luar shell navigasi bawah).
class PackageDetailScreen extends StatefulWidget {
  const PackageDetailScreen({
    super.key,
    required this.packageId,
  });

  final String packageId;

  @override
  State<PackageDetailScreen> createState() => _PackageDetailScreenState();
}

class _PackageDetailScreenState extends State<PackageDetailScreen> {
  McuPackage? _package;
  bool _isLoading = true;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadPackage());
  }

  Future<void> _loadPackage() async {
    if (!mounted) return;
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final facilityId =
          context.read<FacilityProvider>().activeFacility?.id ?? '';
      final pkg = await context.read<PackageProvider>().getPackageById(
            facilityId: facilityId,
            packageId: widget.packageId,
          );
      if (!mounted) return;
      setState(() {
        _package = pkg;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _errorMessage = e.toString().replaceFirst('Exception: ', '');
        _isLoading = false;
      });
    }
  }

  void _handleBack() {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(AppRoutes.home);
    }
  }

  @override
  Widget build(BuildContext context) {
    final primary = Theme.of(context).colorScheme.primary;
    final softBg = AppColors.softFromPrimary(primary);
    final pkg = _package;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: _buildBody(primary, softBg, pkg),
      ),
      bottomNavigationBar: pkg == null
          ? null
          : Container(
              decoration: BoxDecoration(
                color: AppColors.surface,
                border: const Border(
                  top: BorderSide(color: AppColors.border, width: 1),
                ),
                boxShadow: AppSpacing.floatingCardShadow,
              ),
              child: SafeArea(
                top: false,
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.screenHorizontal,
                    vertical: AppSpacing.sm,
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Total Harga',
                              style: AppTypography.caption(
                                color: AppColors.textSecondary,
                              ),
                            ),
                            Text(
                              AppFormatters.rupiah(pkg.price),
                              style: AppTypography.number(
                                fontSize: 18,
                                fontWeight: FontWeight.w600,
                                color: primary,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: AppSpacing.md),
                      Expanded(
                        child: AppButton(
                          label: 'Pesan',
                          onPressed: () => context.push(
                            AppRoutes.bookingFormLocation(pkg.id),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
    );
  }

  Widget _buildHeader() {
    return Row(
      children: [
        SizedBox(
          width: AppSpacing.minTapTarget,
          height: AppSpacing.minTapTarget,
          child: IconButton(
            tooltip: 'Kembali',
            padding: EdgeInsets.zero,
            alignment: Alignment.centerLeft,
            onPressed: _handleBack,
            icon: const Icon(
              LucideIcons.arrowLeft,
              size: AppSpacing.lg,
              color: AppColors.textPrimary,
            ),
          ),
        ),
        Text('Detail Paket', style: AppTypography.title()),
      ],
    );
  }

  Widget _buildBody(Color primary, Color softBg, McuPackage? pkg) {
    if (_isLoading) {
      return SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.screenHorizontal,
          AppSpacing.sm,
          AppSpacing.screenHorizontal,
          AppSpacing.xl,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildHeader(),
            const SizedBox(height: AppSpacing.md),
            const SkeletonBox(height: 84),
            const SizedBox(height: AppSpacing.xl),
            const SkeletonBox(height: 92),
            const SizedBox(height: AppSpacing.xl),
            const SkeletonBox(height: 120),
            const SizedBox(height: AppSpacing.md),
            const SkeletonBox(height: 140),
          ],
        ),
      );
    }

    if (_errorMessage != null) {
      return Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.screenHorizontal,
              AppSpacing.sm,
              AppSpacing.screenHorizontal,
              0,
            ),
            child: _buildHeader(),
          ),
          Expanded(
            child: ErrorState(
              message: _errorMessage!,
              onRetry: _loadPackage,
            ),
          ),
        ],
      );
    }

    if (pkg == null) {
      return Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.screenHorizontal,
              AppSpacing.sm,
              AppSpacing.screenHorizontal,
              0,
            ),
            child: _buildHeader(),
          ),
          Expanded(
            child: EmptyState(
              icon: LucideIcons.packageX,
              title: 'Paket Tidak Ditemukan',
              message:
                  'Paket yang Anda cari tidak tersedia atau sudah tidak aktif.',
              actionLabel: 'Kembali',
              onAction: _handleBack,
            ),
          ),
        ],
      );
    }

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.screenHorizontal,
        AppSpacing.sm,
        AppSpacing.screenHorizontal,
        AppSpacing.xl,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildHeader(),
          const SizedBox(height: AppSpacing.md),

          // Ikon paket besar + nama + harga & harga coret (kontras diperjelas)
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Container(
                width: 76,
                height: 76,
                decoration: BoxDecoration(
                  color: softBg,
                  borderRadius: AppRadius.cardAll,
                ),
                child: Icon(
                  pkg.icon,
                  size: AppSpacing.xxl,
                  color: primary,
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(pkg.name, style: AppTypography.sectionTitle()),
                    const SizedBox(height: AppSpacing.xxs),
                    Text(
                      'Kategori ${pkg.category.label}',
                      style: AppTypography.caption(
                        color: AppColors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Wrap(
                      crossAxisAlignment: WrapCrossAlignment.center,
                      spacing: AppSpacing.xs,
                      children: [
                        Text(
                          AppFormatters.rupiah(pkg.price),
                          style: AppTypography.number(
                            fontSize: 18,
                            fontWeight: FontWeight.w600,
                            color: primary,
                          ),
                        ),
                        if (pkg.originalPrice != null)
                          Text(
                            AppFormatters.rupiah(pkg.originalPrice!),
                            style: AppTypography.number(
                              fontSize: 12,
                              fontWeight: FontWeight.w400,
                              color: AppColors.textStrike,
                            ).copyWith(
                              decoration: TextDecoration.lineThrough,
                              decorationColor: AppColors.textStrike,
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.xl),

          // StatTrio: jumlah pos, estimasi durasi, puasa
          StatTrio(
            first: StatTrioItem(
              icon: LucideIcons.mapPin,
              value: '${pkg.stationCount} Pos',
              label: 'Alur MCU',
            ),
            second: StatTrioItem(
              icon: LucideIcons.clock,
              value: pkg.durationLabel,
              label: 'Durasi',
            ),
            third: StatTrioItem(
              icon: LucideIcons.utensilsCrossed,
              value: pkg.fastingLabel,
              label: 'Puasa',
            ),
          ),
          const SizedBox(height: AppSpacing.xl),

          // Bagian Tentang Paket
          const SectionHeader(title: 'Tentang Paket'),
          const SizedBox(height: AppSpacing.xs),
          Text(
            pkg.description,
            style: AppTypography.body(color: AppColors.textSecondary),
          ),
          const SizedBox(height: AppSpacing.xl),

          // Bagian Isi Pemeriksaan per pos berurutan
          const SectionHeader(title: 'Isi Pemeriksaan'),
          const SizedBox(height: AppSpacing.md),
          ...pkg.stations.map(
            (group) => Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.md),
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.all(AppSpacing.md),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: AppRadius.xlAll,
                  boxShadow: AppSpacing.floatingCardShadow,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${group.order}. ${group.stationName}',
                      style: AppTypography.body(
                        fontWeight: FontWeight.w700,
                        color: primary,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    ...group.items.map(
                      (item) => Padding(
                        padding: const EdgeInsets.only(
                          top: AppSpacing.labelGap,
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Icon(
                              LucideIcons.check,
                              size: AppSpacing.iconSm,
                              color: primary,
                            ),
                            const SizedBox(width: AppSpacing.xs),
                            Expanded(
                              child: Text(item, style: AppTypography.body()),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
