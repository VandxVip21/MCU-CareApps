import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:qr_flutter/qr_flutter.dart';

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
import '../../../../core/widgets/skeleton_box.dart';
import '../../../../core/widgets/status_badge.dart';
import '../../../auth/providers/auth_provider.dart';
import '../../../clinic/providers/facility_provider.dart';
import '../../../home/data/package_repository.dart';
import '../../../home/models/mcu_package.dart';
import '../../models/booking_models.dart';
import '../../providers/booking_provider.dart';

/// Tab E-Tiket (`/booking` pada shell): tiket QR lokal, checklist persiapan
/// sebelum datang, dan pembatalan booking.
class ETicketScreen extends StatefulWidget {
  const ETicketScreen({super.key});

  @override
  State<ETicketScreen> createState() => _ETicketScreenState();
}

class _ETicketScreenState extends State<ETicketScreen> {
  String? _requestedPrepBookingId;

  static const List<String> _cancelReasons = [
    'Jadwal bentrok',
    'Sakit',
    'Ingin ganti jadwal',
    'Lainnya',
  ];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _bindStream());
  }

  void _bindStream({bool forceReconnect = false}) {
    if (!mounted) return;
    final facilityId =
        context.read<FacilityProvider>().activeFacility?.id ?? '';
    final patientId = context.read<AuthProvider>().currentPatient?.id ?? '';
    if (facilityId.isEmpty || patientId.isEmpty) return;

    context.read<BookingProvider>().watchActiveBooking(
          facilityId: facilityId,
          patientId: patientId,
          forceReconnect: forceReconnect,
        );
  }

  void _ensurePreparationLoaded(BookingRecord booking) {
    if (_requestedPrepBookingId == booking.id) return;
    _requestedPrepBookingId = booking.id;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      context.read<BookingProvider>().loadPreparation(
            booking: booking,
            packageRepository: context.read<PackageRepository>(),
          );
    });
  }

  void _showCancelSheet(BookingRecord booking) {
    String? selectedReason;
    String? sheetError;
    bool isSubmitting = false;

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
                    Text('Batalkan booking?', style: AppTypography.title()),
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      'Pilih alasan pembatalan jadwal ${booking.packageName}.',
                      style: AppTypography.body(color: AppColors.textSecondary),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    Wrap(
                      spacing: AppSpacing.xs,
                      runSpacing: AppSpacing.xs,
                      children: _cancelReasons.map((reason) {
                        return AppChip(
                          label: reason,
                          isSelected: selectedReason == reason,
                          onTap: isSubmitting
                              ? null
                              : () => setModalState(() {
                                    selectedReason = reason;
                                    sheetError = null;
                                  }),
                        );
                      }).toList(),
                    ),
                    if (sheetError != null) ...[
                      const SizedBox(height: AppSpacing.md),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(AppSpacing.sm),
                        decoration: BoxDecoration(
                          color: AppColors.errorSoft,
                          borderRadius: AppRadius.lgAll,
                          border: Border.all(
                            color: AppColors.error.withValues(alpha: 0.3),
                            width: 1,
                          ),
                        ),
                        child: Text(
                          sheetError!,
                          style: AppTypography.caption(color: AppColors.error),
                        ),
                      ),
                    ],
                    const SizedBox(height: AppSpacing.xl),
                    AppButton(
                      label: 'Ya, Batalkan',
                      isDestructive: true,
                      isLoading: isSubmitting,
                      onPressed: (selectedReason == null || isSubmitting)
                          ? null
                          : () async {
                              setModalState(() {
                                isSubmitting = true;
                                sheetError = null;
                              });
                              try {
                                await this
                                    .context
                                    .read<BookingProvider>()
                                    .cancelActiveBooking(
                                      reason: selectedReason!,
                                    );
                                if (!sheetContext.mounted) return;
                                Navigator.of(sheetContext).pop();
                                if (!mounted) return;
                                _requestedPrepBookingId = null;
                                ScaffoldMessenger.of(this.context).showSnackBar(
                                  const SnackBar(
                                    content: Text('Booking dibatalkan'),
                                  ),
                                );
                              } catch (e) {
                                setModalState(() {
                                  isSubmitting = false;
                                  sheetError = e
                                      .toString()
                                      .replaceFirst('Exception: ', '');
                                });
                              }
                            },
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    AppButton(
                      label: 'Kembali',
                      variant: AppButtonVariant.outline,
                      onPressed: isSubmitting
                          ? null
                          : () => Navigator.of(sheetContext).pop(),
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
    final facility = context.watch<FacilityProvider>().activeFacility;
    final patient = context.watch<AuthProvider>().currentPatient;
    final bookingProvider = context.watch<BookingProvider>();

    final booking = bookingProvider.activeBooking;
    if (booking != null) {
      _ensurePreparationLoaded(booking);
    } else {
      _requestedPrepBookingId = null;
    }

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: _buildBody(
          primary: primary,
          clinicDisplayName: facility?.displayName ?? 'MCU-Care',
          patientName: patient?.name ?? 'Pasien',
          nikMasked: patient?.nikMasked ?? '-',
          bookingProvider: bookingProvider,
          booking: booking,
        ),
      ),
    );
  }

  Widget _buildBody({
    required Color primary,
    required String clinicDisplayName,
    required String patientName,
    required String nikMasked,
    required BookingProvider bookingProvider,
    required BookingRecord? booking,
  }) {
    if (bookingProvider.isLoadingActive && booking == null) {
      return const SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(
          AppSpacing.screenHorizontal,
          AppSpacing.md,
          AppSpacing.screenHorizontal,
          AppSpacing.xl,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SkeletonBox(width: 140, height: 28, borderRadius: AppRadius.mdAll),
            SizedBox(height: AppSpacing.md),
            SkeletonBox(height: 420),
            SizedBox(height: AppSpacing.xl),
            SkeletonBox(height: 180),
          ],
        ),
      );
    }

    if (bookingProvider.activeBookingError != null && booking == null) {
      return ErrorState(
        message: bookingProvider.activeBookingError!,
        onRetry: () => _bindStream(forceReconnect: true),
      );
    }

    // Keadaan A: belum ada booking aktif
    if (booking == null) {
      return EmptyState(
        icon: LucideIcons.ticket,
        title: 'Belum ada booking',
        message:
            'Pesan paket Medical Check-Up untuk mendapatkan E-Tiket QR dan panduan persiapan Anda.',
        actionLabel: 'Lihat Paket',
        onAction: () => context.go(AppRoutes.home),
      );
    }

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.screenHorizontal,
        AppSpacing.md,
        AppSpacing.screenHorizontal,
        AppSpacing.xl,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('E-Tiket', style: AppTypography.display()),
          const SizedBox(height: AppSpacing.md),

          // B & C: KARTU TIKET
          _TicketCard(
            clinicDisplayName: clinicDisplayName,
            booking: booking,
            patientName: patientName,
            nikMasked: nikMasked,
            primary: primary,
            onOpenTracker: () => context.go(AppRoutes.tracker),
            onOpenResults: () => context.push(
              AppRoutes.resultDetailLocation(booking.id),
            ),
          ),
          const SizedBox(height: AppSpacing.xl),

          // D: BAGIAN PERSIAPAN SEBELUM DATANG (informasi baca saja)
          Text(
            'Persiapan Sebelum Datang',
            style: AppTypography.sectionTitle(),
          ),
          const SizedBox(height: AppSpacing.xxs),
          Text(
            'Harap perhatikan hal berikut sebelum hari pemeriksaan.',
            style: AppTypography.caption(color: AppColors.textSecondary),
          ),
          const SizedBox(height: AppSpacing.md),

          // Kartu Puasa
          _FastingCard(booking: booking, primary: primary),
          const SizedBox(height: AppSpacing.md),

          // Daftar informasi PreparationItem (baca saja)
          _buildPreparationSection(booking, bookingProvider, primary),

          // E: Tombol Batalkan Booking (HANYA tampil bila status booked)
          if (booking.status.canShowCancelButton) ...[
            const SizedBox(height: AppSpacing.xl),
            AppButton(
              label: 'Batalkan Booking',
              variant: AppButtonVariant.outline,
              isDestructive: true,
              isLoading: bookingProvider.isCancelling,
              onPressed: () => _showCancelSheet(booking),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildPreparationSection(
    BookingRecord booking,
    BookingProvider bookingProvider,
    Color primary,
  ) {
    if (bookingProvider.isLoadingPreparation &&
        bookingProvider.preparationItems.isEmpty) {
      return const Column(
        children: [
          SkeletonBox(height: 56),
          SizedBox(height: AppSpacing.xs),
          SkeletonBox(height: 56),
          SizedBox(height: AppSpacing.xs),
          SkeletonBox(height: 56),
        ],
      );
    }

    if (bookingProvider.preparationError != null &&
        bookingProvider.preparationItems.isEmpty) {
      return ErrorState(
        message: bookingProvider.preparationError!,
        onRetry: () => bookingProvider.loadPreparation(
          booking: booking,
          packageRepository: context.read<PackageRepository>(),
          forceReload: true,
        ),
      );
    }

    if (bookingProvider.preparationItems.isEmpty) {
      return const SizedBox.shrink();
    }

    return Container(
      width: double.infinity,
      padding: AppSpacing.cardPadding,
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: AppRadius.xlAll,
        boxShadow: AppSpacing.floatingCardShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: List.generate(bookingProvider.preparationItems.length, (i) {
          final item = bookingProvider.preparationItems[i];
          final isLast = i == bookingProvider.preparationItems.length - 1;
          return Padding(
            padding: EdgeInsets.only(bottom: isLast ? 0 : AppSpacing.sm),
            child: _PreparationInfoRow(
              item: item,
              primary: primary,
            ),
          );
        }),
      ),
    );
  }
}

class _TicketCard extends StatelessWidget {
  const _TicketCard({
    required this.clinicDisplayName,
    required this.booking,
    required this.patientName,
    required this.nikMasked,
    required this.primary,
    required this.onOpenTracker,
    required this.onOpenResults,
  });

  final String clinicDisplayName;
  final BookingRecord booking;
  final String patientName;
  final String nikMasked;
  final Color primary;
  final VoidCallback onOpenTracker;
  final VoidCallback onOpenResults;

  Widget _buildStatusBody() {
    switch (booking.status) {
      case BookingStatus.booked:
        return Column(
          children: [
            Center(
              child: TicketQrBox(
                data: booking.qrToken,
                bookingCode: booking.bookingCode,
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              'Tunjukkan QR ini di loket saat check-in.',
              textAlign: TextAlign.center,
              style: AppTypography.caption(color: AppColors.textSecondary),
            ),
          ],
        );
      case BookingStatus.checkedIn:
        return _TicketStatusBanner(
          icon: LucideIcons.circleCheck,
          iconColor: AppColors.success,
          backgroundColor: AppColors.successSoft,
          borderColor: AppColors.success.withValues(alpha: 0.25),
          title: 'Anda sudah check-in',
          titleColor: AppColors.successText,
          subtitle:
              'Ikuti urutan pos pemeriksaan Anda secara langsung di Tracker.',
          actionLabel: 'Lihat Tracker',
          onAction: onOpenTracker,
        );
      case BookingStatus.inProgress:
        return _TicketStatusBanner(
          icon: LucideIcons.activity,
          iconColor: AppColors.statusInfoText,
          backgroundColor: AppColors.statusInfoSoft,
          borderColor: AppColors.statusInfoText.withValues(alpha: 0.25),
          title: 'Pemeriksaan sedang berlangsung',
          titleColor: AppColors.statusInfoText,
          subtitle:
              'Pantau progres pos pemeriksaan Anda secara langsung di Tracker.',
          actionLabel: 'Lihat Tracker',
          onAction: onOpenTracker,
        );
      case BookingStatus.awaitingValidation:
        return _TicketStatusBanner(
          icon: LucideIcons.stethoscope,
          iconColor: AppColors.statusWarningText,
          backgroundColor: AppColors.statusWarningSoft,
          borderColor: AppColors.statusWarningText.withValues(alpha: 0.25),
          title: 'Pemeriksaan selesai',
          titleColor: AppColors.statusWarningText,
          subtitle: 'Menunggu validasi dokter',
          actionLabel: 'Lihat Tracker',
          onAction: onOpenTracker,
        );
      case BookingStatus.published:
        return _TicketStatusBanner(
          icon: LucideIcons.fileCheck,
          iconColor: AppColors.success,
          backgroundColor: AppColors.successSoft,
          borderColor: AppColors.success.withValues(alpha: 0.25),
          title: 'Hasil sudah siap',
          titleColor: AppColors.successText,
          subtitle:
              'Hasil Medical Check-Up Anda telah divalidasi dokter dan siap dilihat.',
          actionLabel: 'Lihat Hasil',
          onAction: onOpenResults,
        );
      case BookingStatus.cancelled:
      case BookingStatus.noShow:
        return const SizedBox.shrink();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: AppSpacing.cardPadding,
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: AppRadius.xlAll,
        boxShadow: AppSpacing.floatingCardShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Header kartu: nama klinik (kecil primary, tanpa logo) + StatusBadge
          Row(
            children: [
              Expanded(
                child: Text(
                  clinicDisplayName,
                  style: AppTypography.label(
                    color: primary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.xs),
              StatusBadge.fromBookingStatus(booking.status),
            ],
          ),
          const SizedBox(height: AppSpacing.lg),

          // Area QR (booked) ATAU kartu status sesuai status booking
          _buildStatusBody(),

          const SizedBox(height: AppSpacing.sm),

          // Kode booking dalam BookingCodeChip (bukan monospace)
          Center(child: BookingCodeChip(code: booking.bookingCode)),

          const SizedBox(height: AppSpacing.sm),
          const _DashedDivider(),
          const SizedBox(height: AppSpacing.md),

          // Baris informasi pasien & jadwal
          _TicketInfoRow(label: 'Nama Pasien', value: patientName),
          const SizedBox(height: AppSpacing.xs),
          _TicketInfoRow(
            label: 'NIK',
            value: formatNikMasked(nikMasked),
            useNumberStyle: true,
          ),
          const SizedBox(height: AppSpacing.xs),
          _TicketInfoRow(label: 'Paket', value: booking.packageName),
          const SizedBox(height: AppSpacing.xs),
          _TicketInfoRow(
            label: 'Tanggal',
            value: AppFormatters.dateFull(booking.date),
          ),
          const SizedBox(height: AppSpacing.xs),
          _TicketInfoRow(
            label: 'Sesi',
            value: booking.sessionLabel,
            useNumberStyle: true,
          ),

          const SizedBox(height: AppSpacing.md),
          const Divider(),
          const SizedBox(height: AppSpacing.md),

          // Baris pembayaran di klinik
          Row(
            children: [
              Expanded(
                child: Text(
                  'Bayar di klinik',
                  style: AppTypography.body(color: AppColors.textSecondary),
                ),
              ),
              StatusBadge.fromPaymentStatus(booking.paymentStatus),
            ],
          ),
          const SizedBox(height: AppSpacing.xs),
          _TicketInfoRow(
            label: 'Total Harga',
            value: AppFormatters.rupiah(booking.totalPrice),
            valueColor: primary,
            boldValue: true,
            useNumberStyle: true,
          ),
        ],
      ),
    );
  }
}

class _TicketStatusBanner extends StatelessWidget {
  const _TicketStatusBanner({
    required this.icon,
    required this.iconColor,
    required this.backgroundColor,
    required this.borderColor,
    required this.title,
    required this.titleColor,
    required this.subtitle,
    required this.actionLabel,
    required this.onAction,
  });

  final IconData icon;
  final Color iconColor;
  final Color backgroundColor;
  final Color borderColor;
  final String title;
  final Color titleColor;
  final String subtitle;
  final String actionLabel;
  final VoidCallback onAction;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: AppRadius.lgAll,
        border: Border.all(color: borderColor, width: 1),
      ),
      child: Column(
        children: [
          Icon(icon, size: AppSpacing.xxl, color: iconColor),
          const SizedBox(height: AppSpacing.xs),
          Text(
            title,
            textAlign: TextAlign.center,
            style: AppTypography.title(color: titleColor),
          ),
          const SizedBox(height: AppSpacing.xxs),
          Text(
            subtitle,
            textAlign: TextAlign.center,
            style: AppTypography.caption(color: AppColors.textSecondary),
          ),
          const SizedBox(height: AppSpacing.md),
          AppButton(label: actionLabel, onPressed: onAction),
        ],
      ),
    );
  }
}

class _FastingCard extends StatelessWidget {
  const _FastingCard({
    required this.booking,
    required this.primary,
  });

  final BookingRecord booking;
  final Color primary;

  @override
  Widget build(BuildContext context) {
    final softBg = AppColors.softFromPrimary(primary);
    final fastingStart = booking.fastingStartDateTime;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: softBg,
        borderRadius: AppRadius.xlAll,
        border: Border.all(
          color: primary.withValues(alpha: 0.2),
          width: 1,
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: AppRadius.lgAll,
            ),
            child: Icon(
              LucideIcons.utensilsCrossed,
              size: AppSpacing.lg,
              color: primary,
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Puasa',
                  style: AppTypography.body(
                    color: primary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: AppSpacing.xxs),
                Text(
                  fastingStart == null
                      ? 'Tidak perlu puasa'
                      : 'Mulai puasa paling lambat: ${AppFormatters.dateFullWithTime(fastingStart)}',
                  style: AppTypography.body(color: AppColors.textPrimary),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _PreparationInfoRow extends StatelessWidget {
  const _PreparationInfoRow({
    required this.item,
    required this.primary,
  });

  final PreparationItem item;
  final Color primary;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 6,
          height: 6,
          margin: const EdgeInsets.only(top: 7),
          decoration: BoxDecoration(
            color: primary,
            shape: BoxShape.circle,
          ),
        ),
        const SizedBox(width: AppSpacing.sm),
        Expanded(
          child: Text(
            item.text,
            textAlign: TextAlign.left,
            style: AppTypography.body(),
          ),
        ),
      ],
    );
  }
}

class _TicketInfoRow extends StatelessWidget {
  const _TicketInfoRow({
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

class _DashedDivider extends StatelessWidget {
  const _DashedDivider();

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 1,
      width: double.infinity,
      child: CustomPaint(painter: _DashedLinePainter()),
    );
  }
}

class _DashedLinePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = AppColors.border
      ..strokeWidth = 1;
    const dashWidth = 6.0;
    const dashSpace = 4.0;
    var startX = 0.0;
    while (startX < size.width) {
      canvas.drawLine(
        Offset(startX, 0),
        Offset((startX + dashWidth).clamp(0, size.width), 0),
        paint,
      );
      startX += dashWidth + dashSpace;
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Kotak QR lokal hitam di atas putih dengan quiet zone untuk pemindaian loket.
/// [data] WAJIB berisi `qr_token` saja (tanpa NIK, nama, atau data pribadi).
class TicketQrBox extends StatelessWidget {
  const TicketQrBox({
    super.key,
    required this.data,
    required this.bookingCode,
  });

  final String data;
  final String bookingCode;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Kode QR tiket, kode booking $bookingCode',
      image: true,
      child: Container(
        padding: const EdgeInsets.all(AppSpacing.md),
        decoration: BoxDecoration(
          color: const Color(0xFFFFFFFF),
          borderRadius: AppRadius.lgAll,
          border: Border.all(color: AppColors.border, width: 1),
        ),
        child: QrImageView(
          data: data,
          version: QrVersions.auto,
          size: 220,
          backgroundColor: const Color(0xFFFFFFFF),
          eyeStyle: const QrEyeStyle(
            eyeShape: QrEyeShape.square,
            color: Color(0xFF000000),
          ),
          dataModuleStyle: const QrDataModuleStyle(
            dataModuleShape: QrDataModuleShape.square,
            color: Color(0xFF000000),
          ),
        ),
      ),
    );
  }
}
