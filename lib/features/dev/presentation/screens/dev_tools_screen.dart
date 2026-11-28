import 'package:flutter/foundation.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../../core/constants/app_radius.dart';
import '../../../../core/constants/app_spacing.dart';
import '../../../../core/router/app_routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_chip.dart';
import '../../../../core/widgets/demo_mode_badge.dart';
import '../../../../core/widgets/status_badge.dart';
import '../../../auth/providers/auth_provider.dart';
import '../../../booking/providers/booking_provider.dart';
import '../../../clinic/providers/facility_provider.dart';
import '../../../home/data/package_repository.dart';
import '../../../home/providers/notification_provider.dart';
import '../../../home/providers/package_provider.dart';
import '../../../results/providers/result_provider.dart';

/// Layar simulasi loket, tracker pos, validasi dokter, dan reset data tiruan.
///
/// Dipakai pada `/dev/tools` (debug) dan `/demo-tools` (saat `DEMO_MODE=true`).
class DevToolsScreen extends StatefulWidget {
  const DevToolsScreen({
    super.key,
    this.isDemoMode = false,
  });

  final bool isDemoMode;

  @override
  State<DevToolsScreen> createState() => _DevToolsScreenState();
}

class _DevToolsScreenState extends State<DevToolsScreen> {
  bool _isResetting = false;

  void _showSnack(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _handleResetMockData() async {
    setState(() => _isResetting = true);
    try {
      final packageRepo = context.read<PackageRepository>();
      final packageProvider = context.read<PackageProvider>();
      final bookingProvider = context.read<BookingProvider>();
      final notificationProvider = context.read<NotificationProvider>();
      final resultProvider = context.read<ResultProvider>();
      final facilityId =
          context.read<FacilityProvider>().activeFacility?.id ?? '';
      final patientId = context.read<AuthProvider>().currentPatient?.id ?? '';

      packageRepo.setSimulateError(false);
      packageProvider.clearFilters();
      // resetAll() juga membersihkan penanda lokal hasil yang sudah dibuka.
      await bookingProvider.resetAll();
      await notificationProvider.resetAll();

      await Future.wait([
        packageProvider.loadPackages(facilityId),
        if (patientId.isNotEmpty) ...[
          notificationProvider.loadNotifications(
            facilityId: facilityId,
            patientId: patientId,
          ),
          resultProvider.loadSummaries(
            facilityId: facilityId,
            patientId: patientId,
          ),
        ],
      ]);

      _showSnack('Data tiruan berhasil direset');
    } finally {
      if (mounted) {
        setState(() => _isResetting = false);
      }
    }
  }

  Future<void> _handleRecordPayment() async {
    final updated =
        await context.read<BookingProvider>().recordActiveBookingPaymentDev();
    _showSnack(
      updated != null
          ? 'Pembayaran loket dicatat (Lunas)'
          : 'Tidak ada booking aktif',
    );
  }

  Future<void> _handleCheckInBooking() async {
    final updated =
        await context.read<BookingProvider>().checkInActiveBookingDev();
    _showSnack(
      updated != null
          ? 'Booking aktif berhasil di-check-in'
          : 'Tidak ada booking aktif',
    );
  }

  Future<void> _runTrackerAction(
    Future<String> Function() action,
  ) async {
    try {
      final message = await action();
      _showSnack(message);
    } catch (e) {
      _showSnack(e.toString().replaceFirst('Exception: ', ''));
    }
  }

  @override
  Widget build(BuildContext context) {
    final packageRepo = context.read<PackageRepository>();
    final bookingProvider = context.watch<BookingProvider>();
    final activeBooking = bookingProvider.activeBooking;
    final activeStation = bookingProvider.currentTrackerStation;
    final primary = Theme.of(context).colorScheme.primary;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.screenHorizontal,
            AppSpacing.sm,
            AppSpacing.screenHorizontal,
            AppSpacing.xl,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  SizedBox(
                    width: AppSpacing.minTapTarget,
                    height: AppSpacing.minTapTarget,
                    child: IconButton(
                      tooltip: 'Kembali',
                      padding: EdgeInsets.zero,
                      alignment: Alignment.centerLeft,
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
                  Expanded(
                    child: Text(
                      widget.isDemoMode
                          ? 'Panel Demo'
                          : 'Alat Pengembang (Debug)',
                      style: AppTypography.title(),
                    ),
                  ),
                  if (widget.isDemoMode) const DemoModeBadge(),
                ],
              ),
              const SizedBox(height: AppSpacing.lg),

              // Simulasi Loket (Pembayaran & Check-in)
              Container(
                width: double.infinity,
                padding: AppSpacing.cardPadding,
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: AppRadius.xlAll,
                  boxShadow: AppSpacing.floatingCardShadow,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            'Simulasi Loket Klinik',
                            style: AppTypography.title(),
                          ),
                        ),
                        if (activeBooking != null)
                          StatusBadge.fromBookingStatus(activeBooking.status),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      activeBooking == null
                          ? 'Belum ada booking aktif untuk disimulasikan.'
                          : 'Booking aktif: ${activeBooking.bookingCode}',
                      style: AppTypography.body(color: AppColors.textSecondary),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    AppButton(
                      label: 'Catat pembayaran (loket)',
                      onPressed:
                          activeBooking == null ? null : _handleRecordPayment,
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    AppButton(
                      label: 'Check-in booking aktif',
                      variant: AppButtonVariant.outline,
                      onPressed:
                          activeBooking == null ? null : _handleCheckInBooking,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.md),

              // Simulasi Granular Tracker Pos (Tahap F4)
              Container(
                width: double.infinity,
                padding: AppSpacing.cardPadding,
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: AppRadius.xlAll,
                  boxShadow: AppSpacing.floatingCardShadow,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Simulasi Tracker Pos', style: AppTypography.title()),
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      activeStation == null
                          ? 'Tidak ada pos aktif saat ini.'
                          : 'Pos aktif: ${activeStation.order}. ${activeStation.stationName} '
                              '(${activeStation.status.name}, antrean: ${activeStation.queueAhead})',
                      style: AppTypography.body(color: AppColors.textSecondary),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    AppButton(
                      label: 'Mulai pos aktif',
                      onPressed: activeBooking == null
                          ? null
                          : () => _runTrackerAction(() async {
                                final s = await context
                                    .read<BookingProvider>()
                                    .startActiveStationDev();
                                return 'Pos "${s.stationName}" dimulai';
                              }),
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    AppButton(
                      label: 'Selesaikan pos aktif',
                      variant: AppButtonVariant.outline,
                      onPressed: activeBooking == null
                          ? null
                          : () => _runTrackerAction(() async {
                                final b = await context
                                    .read<BookingProvider>()
                                    .completeActiveStationDev();
                                return 'Pos selesai • Status: ${b.status.label}';
                              }),
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    AppButton(
                      label: 'Lewati pos aktif',
                      variant: AppButtonVariant.outline,
                      onPressed: activeBooking == null
                          ? null
                          : () => _runTrackerAction(() async {
                                final b = await context
                                    .read<BookingProvider>()
                                    .skipActiveStationDev();
                                return 'Pos dilewati • Status: ${b.status.label}';
                              }),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    Text(
                      'Atur antrean di depan pos aktif',
                      style: AppTypography.label(fontWeight: FontWeight.w600),
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Wrap(
                      spacing: AppSpacing.xs,
                      runSpacing: AppSpacing.xs,
                      children: [0, 2, 5].map((count) {
                        return AppChip(
                          label: '$count antrean',
                          isSelected: activeStation?.queueAhead == count,
                          enabled: activeBooking != null,
                          onTap: activeBooking == null
                              ? null
                              : () => _runTrackerAction(() async {
                                    final s = await context
                                        .read<BookingProvider>()
                                        .setActiveStationQueueAheadDev(count);
                                    return 'Antrean pos "${s.stationName}" diatur ke $count';
                                  }),
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    AppButton(
                      label: 'Validasi dokter',
                      onPressed: activeBooking == null
                          ? null
                          : () => _runTrackerAction(() async {
                                final b = await context
                                    .read<BookingProvider>()
                                    .validateDoctorDev();
                                return 'Validasi dokter selesai • Status: ${b.status.label}';
                              }),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.md),

              Container(
                width: double.infinity,
                padding: AppSpacing.cardPadding,
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: AppRadius.xlAll,
                  boxShadow: AppSpacing.floatingCardShadow,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Data Tiruan (Mock)', style: AppTypography.title()),
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      'Menghapus booking aktif, mengembalikan kuota slot, '
                      'dan memulihkan notifikasi awal.',
                      style: AppTypography.body(color: AppColors.textSecondary),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    AppButton(
                      label: 'Reset data tiruan',
                      isLoading: _isResetting,
                      onPressed: _handleResetMockData,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.md),

              Container(
                width: double.infinity,
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: AppRadius.xlAll,
                  boxShadow: AppSpacing.floatingCardShadow,
                ),
                child: Material(
                  color: Colors.transparent,
                  borderRadius: AppRadius.xlAll,
                  clipBehavior: Clip.antiAlias,
                  child: SwitchListTile(
                    activeThumbColor: primary,
                    title: Text(
                      'Simulasikan Error Paket',
                      style: AppTypography.body(fontWeight: FontWeight.w600),
                    ),
                    subtitle: Text(
                      'Aktifkan untuk menguji tampilan ErrorState pada katalog paket.',
                      style: AppTypography.caption(
                        color: AppColors.textSecondary,
                      ),
                    ),
                    value: packageRepo.isSimulatingError,
                    onChanged: (enabled) async {
                      packageRepo.setSimulateError(enabled);
                      setState(() {});
                      final facilityId =
                          context.read<FacilityProvider>().activeFacility?.id ??
                              '';
                      await context
                          .read<PackageProvider>()
                          .loadPackages(facilityId);
                    },
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.xl),

              if (!widget.isDemoMode && kDebugMode) ...[
                AppButton(
                  label: 'Buka Galeri Komponen',
                  variant: AppButtonVariant.outline,
                  onPressed: () => context.push(AppRoutes.devGallery),
                ),
                const SizedBox(height: AppSpacing.sm),
              ],
              AppButton(
                label: 'Kembali ke Beranda',
                variant: AppButtonVariant.outline,
                onPressed: () => context.go(AppRoutes.home),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
