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
import '../../../../core/widgets/booking_code_chip.dart';
import '../../../../core/widgets/empty_state.dart';
import '../../../../core/widgets/skeleton_box.dart';
import '../../models/booking_models.dart';
import '../../providers/booking_provider.dart';

/// Layar statis Booking Berhasil (`/booking/success/:bookingId`, tanpa animasi).
/// Tombol kembali perangkat diarahkan ke Beranda (bukan kembali ke form booking).
class BookingSuccessScreen extends StatefulWidget {
  const BookingSuccessScreen({
    super.key,
    required this.bookingId,
  });

  final String bookingId;

  @override
  State<BookingSuccessScreen> createState() => _BookingSuccessScreenState();
}

class _BookingSuccessScreenState extends State<BookingSuccessScreen> {
  BookingRecord? _booking;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadBooking());
  }

  Future<void> _loadBooking() async {
    if (!mounted) return;
    final found = await context
        .read<BookingProvider>()
        .findBookingById(widget.bookingId);
    if (!mounted) return;
    setState(() {
      _booking = found;
      _isLoading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final primary = Theme.of(context).colorScheme.primary;
    final softBg = AppColors.softFromPrimary(primary);

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) {
          context.go(AppRoutes.home);
        }
      },
      child: Scaffold(
        backgroundColor: AppColors.background,
        body: SafeArea(
          child: _buildBody(primary, softBg),
        ),
      ),
    );
  }

  Widget _buildBody(Color primary, Color softBg) {
    if (_isLoading) {
      return const Padding(
        padding: EdgeInsets.all(AppSpacing.screenHorizontal),
        child: Column(
          children: [
            SizedBox(height: AppSpacing.xxl),
            SkeletonBox(width: 72, height: 72, borderRadius: AppRadius.pillAll),
            SizedBox(height: AppSpacing.lg),
            SkeletonBox(height: 220),
          ],
        ),
      );
    }

    final record = _booking;
    if (record == null) {
      return EmptyState(
        icon: LucideIcons.ticketX,
        title: 'Data Booking Tidak Ditemukan',
        message: 'Silakan periksa kembali jadwal aktif Anda di Beranda.',
        actionLabel: 'Kembali ke Beranda',
        onAction: () => context.go(AppRoutes.home),
      );
    }

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.screenHorizontal,
        AppSpacing.xxl,
        AppSpacing.screenHorizontal,
        AppSpacing.xl,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Container(
            width: 72,
            height: 72,
            decoration: const BoxDecoration(
              color: AppColors.successSoft,
              borderRadius: AppRadius.pillAll,
            ),
            child: const Icon(
              LucideIcons.circleCheck,
              size: 40,
              color: AppColors.success,
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          Text(
            'Booking Berhasil',
            textAlign: TextAlign.center,
            style: AppTypography.display(),
          ),
          const SizedBox(height: AppSpacing.labelGap),
          Text(
            'Jadwal Medical Check-Up Anda telah terjadwal.',
            textAlign: TextAlign.center,
            style: AppTypography.body(color: AppColors.textSecondary),
          ),
          const SizedBox(height: AppSpacing.xl),

          // Kartu ringkasan dengan baris terpisah untuk Tanggal dan Sesi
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
                Text(
                  'Kode Booking',
                  style: AppTypography.caption(color: AppColors.textSecondary),
                ),
                const SizedBox(height: AppSpacing.xxs),
                BookingCodeChip(code: record.bookingCode),
                const SizedBox(height: AppSpacing.sm),
                const Divider(),
                const SizedBox(height: AppSpacing.md),
                _SuccessRow(label: 'Paket MCU', value: record.packageName),
                const SizedBox(height: AppSpacing.xs),
                _SuccessRow(
                  label: 'Tanggal',
                  value: AppFormatters.dateFull(record.date),
                ),
                const SizedBox(height: AppSpacing.xs),
                _SuccessRow(
                  label: 'Sesi',
                  value: record.sessionLabel,
                  useNumberStyle: true,
                ),
                const SizedBox(height: AppSpacing.sm),
                const Divider(),
                const SizedBox(height: AppSpacing.sm),
                _SuccessRow(
                  label: 'Total Harga',
                  value: AppFormatters.rupiah(record.totalPrice),
                  valueColor: primary,
                  boldValue: true,
                  useNumberStyle: true,
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.md),

          // Catatan pembayaran di klinik saat check-in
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
                    'Bayar di klinik saat check-in',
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
    );
  }
}

class _SuccessRow extends StatelessWidget {
  const _SuccessRow({
    required this.label,
    required this.value,
    this.valueColor,
    this.boldValue = false,
    this.useNumberStyle = false,
  });

  final String label;
  final String value;
  final Color? valueColor;
  final bool boldValue;
  final bool useNumberStyle;

  @override
  Widget build(BuildContext context) {
    final resolvedColor = valueColor ?? AppColors.textPrimary;
    final resolvedWeight = boldValue ? FontWeight.w700 : FontWeight.w600;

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
