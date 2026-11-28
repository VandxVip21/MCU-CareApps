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
import '../../../../core/widgets/booking_code_chip.dart';
import '../../../../core/widgets/empty_state.dart';
import '../../../../core/widgets/error_state.dart';
import '../../../../core/widgets/section_header.dart';
import '../../../../core/widgets/skeleton_box.dart';
import '../../../../core/widgets/status_badge.dart';
import '../../../auth/providers/auth_provider.dart';
import '../../../clinic/providers/facility_provider.dart';
import '../../../home/models/mcu_package.dart';
import '../../../home/providers/package_provider.dart';
import '../../models/booking_models.dart';
import '../../providers/booking_provider.dart';

/// Layar Pilih Jadwal & Konfirmasi Booking (`/booking/:packageId`, di luar shell).
class BookingScreen extends StatefulWidget {
  const BookingScreen({
    super.key,
    required this.packageId,
  });

  final String packageId;

  @override
  State<BookingScreen> createState() => _BookingScreenState();
}

class _BookingScreenState extends State<BookingScreen> {
  McuPackage? _package;
  bool _loadingPackage = true;
  String? _packageError;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _initData());
  }

  Future<void> _initData() async {
    if (!mounted) return;
    setState(() {
      _loadingPackage = true;
      _packageError = null;
    });

    final facilityId =
        context.read<FacilityProvider>().activeFacility?.id ?? '';
    final patientId = context.read<AuthProvider>().currentPatient?.id ?? '';
    final pkgProvider = context.read<PackageProvider>();
    final bookingProvider = context.read<BookingProvider>();

    try {
      final results = await Future.wait([
        pkgProvider.getPackageById(
          facilityId: facilityId,
          packageId: widget.packageId,
        ),
        bookingProvider.prepareBookingForm(
          facilityId: facilityId,
          patientId: patientId,
        ),
      ]);
      if (!mounted) return;
      setState(() {
        _package = results.first as McuPackage?;
        _loadingPackage = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _packageError = e.toString().replaceFirst('Exception: ', '');
        _loadingPackage = false;
      });
    }
  }

  Future<void> _handleConfirm() async {
    final pkg = _package;
    if (pkg == null) return;

    final facilityId =
        context.read<FacilityProvider>().activeFacility?.id ?? '';
    final patientId = context.read<AuthProvider>().currentPatient?.id ?? '';
    final bookingProvider = context.read<BookingProvider>();

    try {
      final created = await bookingProvider.confirmBooking(
        facilityId: facilityId,
        patientId: patientId,
        package: pkg,
      );
      if (!mounted) return;
      context.go(AppRoutes.bookingSuccessLocation(created.id));
    } on SlotFullException {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Sesi baru saja penuh, pilih sesi lain'),
        ),
      );
    } on ActiveBookingExistsException {
      // Provider sudah memperbarui activeBooking sehingga tampilan beralih otomatis.
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(e.toString().replaceFirst('Exception: ', '')),
        ),
      );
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
    final bookingProvider = context.watch<BookingProvider>();

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: _buildBody(primary, softBg, bookingProvider),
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
        Text('Pilih Jadwal', style: AppTypography.title()),
      ],
    );
  }

  Widget _buildBody(
    Color primary,
    Color softBg,
    BookingProvider bookingProvider,
  ) {
    if (_loadingPackage || bookingProvider.isLoadingSlots) {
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
            const SkeletonBox(height: 60),
            const SizedBox(height: AppSpacing.xl),
            const SkeletonBox(height: 96),
            const SizedBox(height: AppSpacing.xl),
            const SkeletonBox(height: 180),
          ],
        ),
      );
    }

    if (_packageError != null || bookingProvider.slotsError != null) {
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
              message: _packageError ?? bookingProvider.slotsError!,
              onRetry: _initData,
            ),
          ),
        ],
      );
    }

    // Hanya booking yang memblokir (`booked`/`checkedIn`/`inProgress`/`awaitingValidation`)
    // yang menolak form baru. Booking `published` TIDAK memblokir pemesanan baru.
    final blockingBooking = bookingProvider.blockingBooking;
    if (blockingBooking != null) {
      return _buildActiveBookingBlockedView(primary, blockingBooking);
    }

    final pkg = _package;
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
              message: 'Silakan pilih paket Medical Check-Up dari Beranda.',
              actionLabel: 'Kembali ke Beranda',
              onAction: () => context.go(AppRoutes.home),
            ),
          ),
        ],
      );
    }

    final dates = bookingProvider.availableDates;
    final selectedDate = bookingProvider.selectedDate;
    final slotsForDate = bookingProvider.slotsForSelectedDate;
    final selectedSlot = bookingProvider.selectedSlot;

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
          const SizedBox(height: AppSpacing.labelGap),
          Text(
            'Tentukan tanggal dan sesi kedatangan Medical Check-Up Anda.',
            style: AppTypography.body(color: AppColors.textSecondary),
          ),
          const SizedBox(height: AppSpacing.xl),

          // Deret AppChip tanggal geser horizontal (dihitung dari DateTime via intl id_ID)
          const SectionHeader(title: 'Tanggal'),
          const SizedBox(height: AppSpacing.sm),
          if (dates.isEmpty)
            Text(
              'Belum ada tanggal tersedia saat ini.',
              style: AppTypography.body(color: AppColors.textSecondary),
            )
          else
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              clipBehavior: Clip.none,
              child: Row(
                children: List.generate(dates.length, (index) {
                  final date = dates[index];
                  final isSelected = selectedDate != null &&
                      selectedDate.year == date.year &&
                      selectedDate.month == date.month &&
                      selectedDate.day == date.day;
                  final isLast = index == dates.length - 1;
                  return Padding(
                    padding: EdgeInsets.only(right: isLast ? 0 : AppSpacing.xs),
                    child: AppChip(
                      label: AppFormatters.dateDayMonth(date),
                      subtitle: AppFormatters.dayShort(date),
                      isSelected: isSelected,
                      onTap: () => bookingProvider.selectDate(date),
                    ),
                  );
                }),
              ),
            ),
          const SizedBox(height: AppSpacing.xl),

          // Kelompok AppChip sesi
          const SectionHeader(title: 'Sesi Kedatangan'),
          const SizedBox(height: AppSpacing.sm),
          if (selectedDate == null)
            Text(
              'Pilih tanggal terlebih dahulu untuk melihat sesi yang tersedia.',
              style: AppTypography.body(color: AppColors.textSecondary),
            )
          else if (slotsForDate.isEmpty)
            Text(
              'Tidak ada sesi operasional pada tanggal ini.',
              style: AppTypography.body(color: AppColors.textSecondary),
            )
          else
            Wrap(
              spacing: AppSpacing.xs,
              runSpacing: AppSpacing.xs,
              children: slotsForDate.map((slot) {
                return AppChip(
                  label: slot.sessionLabel,
                  subtitle: slot.availabilityLabel,
                  isSelected: selectedSlot?.id == slot.id,
                  enabled: !slot.isFull,
                  subtitleHighlight: slot.isLowQuota,
                  onTap: slot.isFull
                      ? null
                      : () => bookingProvider.selectSlot(slot),
                );
              }).toList(),
            ),
          const SizedBox(height: AppSpacing.xl),

          // Kartu ringkasan: baris terpisah untuk Tanggal dan Sesi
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
                Text('Ringkasan Booking', style: AppTypography.title()),
                const SizedBox(height: AppSpacing.md),
                _BookingSummaryRow(
                  label: 'Paket MCU',
                  value: pkg.name,
                ),
                const SizedBox(height: AppSpacing.xs),
                _BookingSummaryRow(
                  label: 'Tanggal',
                  value: selectedDate != null
                      ? AppFormatters.dateFull(selectedDate)
                      : 'Belum dipilih',
                  mutedValue: selectedDate == null,
                ),
                const SizedBox(height: AppSpacing.xs),
                _BookingSummaryRow(
                  label: 'Sesi',
                  value: selectedSlot?.sessionLabel ?? 'Belum dipilih',
                  mutedValue: selectedSlot == null,
                  useNumberStyle: selectedSlot != null,
                ),
                const SizedBox(height: AppSpacing.sm),
                const Divider(),
                const SizedBox(height: AppSpacing.sm),
                _BookingSummaryRow(
                  label: 'Total Harga',
                  value: AppFormatters.rupiah(pkg.price),
                  valueColor: primary,
                  boldValue: true,
                  useNumberStyle: true,
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.md),

          // Kotak info pembayaran di klinik
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(AppSpacing.md),
            decoration: BoxDecoration(
              color: softBg,
              borderRadius: AppRadius.lgAll,
              border: Border.all(
                color: primary.withValues(alpha: 0.25),
                width: 1,
              ),
            ),
            child: Row(
              children: [
                Icon(
                  LucideIcons.info,
                  size: AppSpacing.iconMd,
                  color: primary,
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Text(
                    'Pembayaran dilakukan di klinik',
                    style: AppTypography.body(
                      color: primary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.xl),

          // Tombol Konfirmasi Booking (nonaktif sampai tanggal & sesi terpilih)
          AppButton(
            label: 'Konfirmasi Booking',
            isLoading: bookingProvider.isSubmitting,
            onPressed: bookingProvider.canConfirm ? _handleConfirm : null,
          ),
        ],
      ),
    );
  }

  Widget _buildActiveBookingBlockedView(
    Color primary,
    BookingRecord activeBooking,
  ) {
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
          const SizedBox(height: AppSpacing.xl),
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
                    Container(
                      width: 44,
                      height: 44,
                      decoration: const BoxDecoration(
                        color: AppColors.statusWarningSoft,
                        borderRadius: AppRadius.lgAll,
                      ),
                      child: const Icon(
                        LucideIcons.calendarClock,
                        size: AppSpacing.lg,
                        color: AppColors.statusWarningText,
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: Text(
                        'Anda masih memiliki booking aktif',
                        style: AppTypography.title(),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  'Setiap pasien hanya dapat memiliki 1 booking aktif pada klinik yang sama.',
                  style: AppTypography.body(color: AppColors.textSecondary),
                ),
                const SizedBox(height: AppSpacing.md),
                const Divider(),
                const SizedBox(height: AppSpacing.md),
                Row(
                  children: [
                    BookingCodeChip(code: activeBooking.bookingCode),
                    const Spacer(),
                    StatusBadge.fromBookingStatus(activeBooking.status),
                  ],
                ),
                const SizedBox(height: AppSpacing.sm),
                _BookingSummaryRow(
                  label: 'Paket MCU',
                  value: activeBooking.packageName,
                ),
                const SizedBox(height: AppSpacing.xs),
                _BookingSummaryRow(
                  label: 'Tanggal',
                  value: AppFormatters.dateFull(activeBooking.date),
                ),
                const SizedBox(height: AppSpacing.xs),
                _BookingSummaryRow(
                  label: 'Sesi',
                  value: activeBooking.sessionLabel,
                ),
                const SizedBox(height: AppSpacing.xl),
                AppButton(
                  label: 'Lihat E-Tiket',
                  onPressed: () => context.go(AppRoutes.booking),
                ),
                const SizedBox(height: AppSpacing.sm),
                AppButton(
                  label: 'Kembali ke Beranda',
                  variant: AppButtonVariant.outline,
                  onPressed: () => context.go(AppRoutes.home),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _BookingSummaryRow extends StatelessWidget {
  const _BookingSummaryRow({
    required this.label,
    required this.value,
    this.valueColor,
    this.boldValue = false,
    this.mutedValue = false,
    this.useNumberStyle = false,
  });

  final String label;
  final String value;
  final Color? valueColor;
  final bool boldValue;
  final bool mutedValue;
  final bool useNumberStyle;

  @override
  Widget build(BuildContext context) {
    final resolvedColor = valueColor ??
        (mutedValue ? AppColors.textSecondary : AppColors.textPrimary);
    final resolvedWeight = boldValue
        ? FontWeight.w700
        : mutedValue
            ? FontWeight.w400
            : FontWeight.w600;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: AppTypography.body(color: AppColors.textSecondary),
        ),
        const SizedBox(width: AppSpacing.md),
        Expanded(
          child: Text(
            value,
            textAlign: TextAlign.right,
            style: useNumberStyle
                ? AppTypography.number(
                    fontSize: 14,
                    color: resolvedColor,
                    fontWeight: resolvedWeight,
                  )
                : AppTypography.body(
                    color: resolvedColor,
                    fontWeight: resolvedWeight,
                  ),
          ),
        ),
      ],
    );
  }
}
