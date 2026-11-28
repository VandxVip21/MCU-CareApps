import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../../core/constants/app_spacing.dart';
import '../../../../core/router/app_routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/app_chip.dart';
import '../../../../core/widgets/app_search_field.dart';
import '../../../../core/widgets/empty_state.dart';
import '../../../../core/widgets/error_state.dart';
import '../../../../core/widgets/package_card.dart';
import '../../../../core/widgets/skeleton_box.dart';
import '../../../clinic/providers/facility_provider.dart';
import '../../models/mcu_package.dart';
import '../../providers/package_provider.dart';

/// Layar Daftar Paket MCU (`/packages?category=`) dengan pencarian lokal
/// dan pemilih kategori.
class PackageListScreen extends StatefulWidget {
  const PackageListScreen({
    super.key,
    this.initialCategory,
  });

  final PackageCategory? initialCategory;

  @override
  State<PackageListScreen> createState() => _PackageListScreenState();
}

class _PackageListScreenState extends State<PackageListScreen> {
  final TextEditingController _searchController = TextEditingController();
  PackageCategory? _selectedCategory;
  String _query = '';

  @override
  void initState() {
    super.initState();
    _selectedCategory = widget.initialCategory;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final pkgProvider = context.read<PackageProvider>();
      if (pkgProvider.packages.isEmpty && !pkgProvider.isLoading) {
        final facilityId =
            context.read<FacilityProvider>().activeFacility?.id ?? '';
        pkgProvider.loadPackages(facilityId);
      }
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _reload() async {
    final facilityId =
        context.read<FacilityProvider>().activeFacility?.id ?? '';
    await context.read<PackageProvider>().loadPackages(facilityId);
  }

  @override
  Widget build(BuildContext context) {
    final pkgProvider = context.watch<PackageProvider>();
    final items = pkgProvider.queryPackages(
      query: _query,
      category: _selectedCategory,
    );
    final title = _selectedCategory != null
        ? 'Paket ${_selectedCategory!.label}'
        : 'Semua Paket';

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.md,
                AppSpacing.sm,
                AppSpacing.screenHorizontal,
                AppSpacing.xs,
              ),
              child: Row(
                children: [
                  SizedBox(
                    width: AppSpacing.minTapTarget,
                    height: AppSpacing.minTapTarget,
                    child: IconButton(
                      tooltip: 'Kembali',
                      onPressed: () {
                        if (context.canPop()) {
                          context.pop();
                        } else {
                          context.go(AppRoutes.home);
                        }
                      },
                      icon: const Icon(
                        LucideIcons.arrowLeft,
                        size: AppSpacing.lg,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.xxs),
                  Expanded(
                    child: Text(title, style: AppTypography.title()),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.screenHorizontal,
              ),
              child: AppSearchField(
                controller: _searchController,
                hintText: 'Cari nama paket MCU...',
                onChanged: (value) => setState(() => _query = value),
                onClear: () => setState(() => _query = ''),
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.screenHorizontal,
              ),
              child: Row(
                children: [
                  AppChip(
                    label: 'Semua',
                    isSelected: _selectedCategory == null,
                    onTap: () => setState(() => _selectedCategory = null),
                  ),
                  ...PackageCategory.values.map(
                    (cat) => Padding(
                      padding: const EdgeInsets.only(left: AppSpacing.xs),
                      child: AppChip(
                        label: cat.label,
                        isSelected: _selectedCategory == cat,
                        onTap: () => setState(() => _selectedCategory = cat),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            Expanded(
              child: _buildBody(pkgProvider, items),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBody(PackageProvider pkgProvider, List<McuPackage> items) {
    if (pkgProvider.isLoading && pkgProvider.packages.isEmpty) {
      return ListView(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.screenHorizontal,
        ),
        children: const [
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
        onRetry: _reload,
      );
    }

    if (items.isEmpty) {
      final hasFilter = _query.trim().isNotEmpty || _selectedCategory != null;
      return EmptyState(
        icon: LucideIcons.searchX,
        title: 'Paket Tidak Ditemukan',
        message: hasFilter
            ? 'Tidak ada paket yang sesuai dengan pencarian atau kategori yang dipilih.'
            : 'Belum ada paket Medical Check-Up yang tersedia.',
        actionLabel: hasFilter ? 'Reset Filter' : null,
        onAction: hasFilter
            ? () {
                _searchController.clear();
                setState(() {
                  _query = '';
                  _selectedCategory = null;
                });
              }
            : null,
      );
    }

    return RefreshIndicator(
      color: Theme.of(context).colorScheme.primary,
      onRefresh: _reload,
      child: ListView.separated(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.screenHorizontal,
          AppSpacing.xs,
          AppSpacing.screenHorizontal,
          AppSpacing.xl,
        ),
        itemCount: items.length,
        separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.md),
        itemBuilder: (context, index) {
          final pkg = items[index];
          return PackageCard(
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
          );
        },
      ),
    );
  }
}
