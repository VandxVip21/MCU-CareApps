import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../../core/constants/app_radius.dart';
import '../../../../core/constants/app_spacing.dart';
import '../../../../core/router/app_routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/utils/app_clock.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/booking_code_chip.dart';
import '../../../../core/widgets/empty_state.dart';
import '../../../../core/widgets/error_state.dart';
import '../../../../core/widgets/skeleton_box.dart';
import '../../../../core/widgets/status_badge.dart';
import '../../../auth/providers/auth_provider.dart';
import '../../../booking/models/booking_models.dart';
import '../../../booking/providers/booking_provider.dart';
import '../../../clinic/providers/facility_provider.dart';
import '../../models/booking_station.dart';
import '../../utils/tracker_estimator.dart';

/// Tab Tracker (`/tracker` pada shell): pelacak antrean pos pemeriksaan
/// bersifat hanya baca (tanpa tombol pemajuan pos untuk pasien).
class TrackerScreen extends StatefulWidget {
  const TrackerScreen({super.key});

  @override
  State<TrackerScreen> createState() => _TrackerScreenState();
}

class _TrackerScreenState extends State<TrackerScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _bindStreams());
  }

  void _bindStreams({bool forceReconnect = false}) {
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

  @override
  Widget build(BuildContext context) {
    final primary = Theme.of(context).colorScheme.primary;
    final clock = context.read<AppClock>();
    final bookingProvider = context.watch<BookingProvider>();

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: _buildBody(
          primary: primary,
          now: clock(),
          bookingProvider: bookingProvider,
        ),
      ),
    );
  }

  Widget _buildBody({
    required Color primary,
    required DateTime now,
    required BookingProvider bookingProvider,
  }) {
    final booking = bookingProvider.activeBooking;
    final snapshot = bookingProvider.trackerSnapshot;

    if (bookingProvider.isLoadingActive && booking == null) {
      return _buildLoadingSkeleton();
    }

    if (bookingProvider.activeBookingError != null && booking == null) {
      return ErrorState(
        message: bookingProvider.activeBookingError!,
        onRetry: () => _bindStreams(forceReconnect: true),
      );
    }

    // Keadaan A: tanpa booking aktif
    if (booking == null) {
      return EmptyState(
        icon: LucideIcons.activity,
        title: 'Belum ada pemeriksaan berlangsung',
        message:
            'Pesan paket Medical Check-Up untuk memantau progres antrean pos pemeriksaan Anda.',
        actionLabel: 'Lihat Paket',
        onAction: () => context.go(AppRoutes.home),
      );
    }

    // Keadaan B: status booked (belum check-in)
    if (booking.status == BookingStatus.booked) {
      return EmptyState(
        icon: LucideIcons.qrCode,
        title: 'Anda belum check-in',
        message: 'Tunjukkan QR tiket di loket untuk memulai.',
        actionLabel: 'Lihat E-Tiket',
        onAction: () => context.go(AppRoutes.booking),
      );
    }

    if (bookingProvider.trackerError != null) {
      return ErrorState(
        message: bookingProvider.trackerError!,
        onRetry: bookingProvider.reconnectTracker,
      );
    }

    if (bookingProvider.isLoadingTracker &&
        bookingProvider.trackerStations.isEmpty) {
      return _buildLoadingSkeleton();
    }

    if (snapshot == null) {
      return _buildLoadingSkeleton();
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
          Text('Tracker', style: AppTypography.display()),
          const SizedBox(height: AppSpacing.md),

          // Ringkasan atas: StatusBadge, kode booking, "Pos x dari n", bar progres tipis
          _TrackerSummaryCard(
            booking: booking,
            snapshot: snapshot,
            primary: primary,
          ),
          const SizedBox(height: AppSpacing.md),

          // Konten khusus sesuai status: C (berjalan), D (awaiting_validation), E (published)
          if (booking.status == BookingStatus.checkedIn ||
              booking.status == BookingStatus.inProgress) ...[
            if (snapshot.activeStation != null) ...[
              _CurrentStationCard(
                station: snapshot.activeStation!,
                nextStation: snapshot.nextStation,
                primary: primary,
              ),
              const SizedBox(height: AppSpacing.md),
              _EstimatedFinishCard(
                stations: snapshot.stations,
                now: now,
                primary: primary,
              ),
              const SizedBox(height: AppSpacing.xl),
            ],
          ] else if (booking.status == BookingStatus.awaitingValidation) ...[
            const _AwaitingValidationCard(),
            const SizedBox(height: AppSpacing.xl),
          ] else if (booking.status == BookingStatus.published) ...[
            _ResultsReadyCard(
              onViewResults: () => context.push(
                AppRoutes.resultDetailLocation(booking.id),
              ),
            ),
            const SizedBox(height: AppSpacing.xl),
          ],

          // Timeline vertikal semua pos berurutan
          Text('Alur Pemeriksaan', style: AppTypography.sectionTitle()),
          const SizedBox(height: AppSpacing.md),
          _StationTimelineCard(
            snapshot: snapshot,
            primary: primary,
          ),
        ],
      ),
    );
  }

  Widget _buildLoadingSkeleton() {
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
          SkeletonBox(height: 112),
          SizedBox(height: AppSpacing.md),
          SkeletonBox(height: 176),
          SizedBox(height: AppSpacing.md),
          SkeletonBox(height: 96),
          SizedBox(height: AppSpacing.xl),
          SkeletonBox(height: 220),
        ],
      ),
    );
  }
}

class _TrackerSummaryCard extends StatelessWidget {
  const _TrackerSummaryCard({
    required this.booking,
    required this.snapshot,
    required this.primary,
  });

  final BookingRecord booking;
  final TrackerSnapshot snapshot;
  final Color primary;

  @override
  Widget build(BuildContext context) {
    final leftLabel = snapshot.allProcessed
        ? 'Semua pos telah dilalui'
        : 'Pos ${snapshot.currentStepNumber} dari ${snapshot.totalCount}';
    final rightLabel = snapshot.skippedCount > 0
        ? '${snapshot.doneCount} selesai · ${snapshot.skippedCount} dilewati'
        : '${snapshot.doneCount} selesai';
    final barSemanticsLabel =
        '${snapshot.doneCount} dari ${snapshot.totalCount} pos selesai, '
        '${snapshot.skippedCount} dilewati';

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
        children: [
          SizedBox(
            width: double.infinity,
            child: Wrap(
              spacing: AppSpacing.xs,
              runSpacing: AppSpacing.xs,
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                StatusBadge.fromBookingStatus(booking.status),
                BookingCodeChip(code: booking.bookingCode),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          Row(
            children: [
              Expanded(
                child: Text(
                  leftLabel,
                  style: AppTypography.body(fontWeight: FontWeight.w700),
                ),
              ),
              const SizedBox(width: AppSpacing.xs),
              Text(
                rightLabel,
                style: AppTypography.caption(color: AppColors.textSecondary),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.xs),
          Semantics(
            label: barSemanticsLabel,
            excludeSemantics: true,
            child: Row(
              children: List.generate(snapshot.stations.length, (index) {
                final status = snapshot.stations[index].status;
                final isLast = index == snapshot.stations.length - 1;
                final BoxDecoration decoration = switch (status) {
                  StationStatus.done => BoxDecoration(
                      color: primary,
                      borderRadius: AppRadius.pillAll,
                    ),
                  StationStatus.skipped => BoxDecoration(
                      color: Colors.transparent,
                      borderRadius: AppRadius.pillAll,
                      border: Border.all(
                        color: AppColors.border,
                        width: 1.5,
                      ),
                    ),
                  StationStatus.waiting || StationStatus.inProgress =>
                    const BoxDecoration(
                      color: AppColors.surfaceMuted,
                      borderRadius: AppRadius.pillAll,
                    ),
                };

                return Expanded(
                  child: Padding(
                    padding: EdgeInsets.only(right: isLast ? 0 : AppSpacing.xxs),
                    child: Container(
                      height: 6,
                      decoration: decoration,
                    ),
                  ),
                );
              }),
            ),
          ),
        ],
      ),
    );
  }
}

class _CurrentStationCard extends StatelessWidget {
  const _CurrentStationCard({
    required this.station,
    required this.nextStation,
    required this.primary,
  });

  final BookingStation station;
  final BookingStation? nextStation;
  final Color primary;

  @override
  Widget build(BuildContext context) {
    final isInProgress = station.status == StationStatus.inProgress;
    final stateLabel = isInProgress ? 'Sedang diperiksa' : 'Menunggu dipanggil';
    final softBg = AppColors.softFromPrimary(primary);

    return Semantics(
      container: true,
      liveRegion: true,
      child: Container(
        width: double.infinity,
        padding: AppSpacing.cardPadding,
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: AppRadius.xlAll,
          border: Border.all(color: primary, width: 1.5),
          boxShadow: AppSpacing.floatingCardShadow,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Text(
                  'SEKARANG',
                  style: AppTypography.label(
                    color: primary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const Spacer(),
                StatusBadge(
                  label: stateLabel,
                  tone: isInProgress
                      ? StatusBadgeTone.info
                      : StatusBadgeTone.warning,
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(station.stationName, style: AppTypography.sectionTitle()),
            const SizedBox(height: AppSpacing.xxs),
            Row(
              children: [
                Icon(
                  LucideIcons.mapPin,
                  size: AppSpacing.iconSm,
                  color: AppColors.textSecondary,
                ),
                const SizedBox(width: AppSpacing.xxs),
                Expanded(
                  child: Text(
                    station.room,
                    style: AppTypography.body(color: AppColors.textSecondary),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(AppSpacing.sm),
              decoration: BoxDecoration(
                color: softBg,
                borderRadius: AppRadius.lgAll,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'No. antrean ${station.queueNo}',
                    style: AppTypography.number(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: primary,
                    ),
                  ),
                  if (!isInProgress) ...[
                    const SizedBox(height: AppSpacing.xxs),
                    Text(
                      'Perkiraan tunggu ± ${station.estimatedWaitMinutes} menit',
                      style: AppTypography.number(
                        fontSize: 14,
                        color: AppColors.textPrimary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            if (nextStation != null) ...[
              const SizedBox(height: AppSpacing.sm),
              Text(
                'Berikutnya: ${nextStation!.stationName}',
                style: AppTypography.caption(color: AppColors.textSecondary),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _EstimatedFinishCard extends StatelessWidget {
  const _EstimatedFinishCard({
    required this.stations,
    required this.now,
    required this.primary,
  });

  final List<BookingStation> stations;
  final DateTime now;
  final Color primary;

  @override
  Widget build(BuildContext context) {
    final estimatedEnd = TrackerEstimator.estimateCompletionTime(
      stations: stations,
      now: now,
    );
    final softBg = AppColors.softFromPrimary(primary);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: AppRadius.xlAll,
        boxShadow: AppSpacing.floatingCardShadow,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: softBg,
              borderRadius: AppRadius.lgAll,
            ),
            child: Icon(
              LucideIcons.clock,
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
                  'Perkiraan Selesai',
                  style: AppTypography.label(
                    color: AppColors.textSecondary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: AppSpacing.xxs),
                Text(
                  AppFormatters.time24(estimatedEnd),
                  style: AppTypography.number(
                    fontSize: 18,
                    fontWeight: FontWeight.w600,
                    color: primary,
                  ),
                ),
                const SizedBox(height: AppSpacing.xxs),
                Text(
                  'Perkiraan, dapat berubah sesuai kondisi antrean.',
                  style: AppTypography.caption(color: AppColors.textSecondary),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _AwaitingValidationCard extends StatelessWidget {
  const _AwaitingValidationCard();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: AppSpacing.cardPadding,
      decoration: BoxDecoration(
        color: AppColors.statusWarningSoft,
        borderRadius: AppRadius.xlAll,
        border: Border.all(
          color: AppColors.statusWarningText.withValues(alpha: 0.25),
          width: 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                LucideIcons.stethoscope,
                size: AppSpacing.xl,
                color: AppColors.statusWarningText,
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Text(
                  'Pemeriksaan selesai',
                  style: AppTypography.title(
                    color: AppColors.statusWarningText,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            'Menunggu validasi dokter. Hasil akan tersedia di tab Hasil setelah divalidasi.',
            style: AppTypography.body(color: AppColors.textPrimary),
          ),
        ],
      ),
    );
  }
}

class _ResultsReadyCard extends StatelessWidget {
  const _ResultsReadyCard({required this.onViewResults});

  final VoidCallback onViewResults;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: AppSpacing.cardPadding,
      decoration: BoxDecoration(
        color: AppColors.successSoft,
        borderRadius: AppRadius.xlAll,
        border: Border.all(
          color: AppColors.success.withValues(alpha: 0.25),
          width: 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                LucideIcons.circleCheck,
                size: AppSpacing.xl,
                color: AppColors.success,
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Text(
                  'Hasil sudah siap',
                  style: AppTypography.title(color: AppColors.successText),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            'Hasil Medical Check-Up Anda telah divalidasi dokter dan siap dilihat.',
            style: AppTypography.body(color: AppColors.textPrimary),
          ),
          const SizedBox(height: AppSpacing.md),
          AppButton(
            label: 'Lihat Hasil',
            onPressed: onViewResults,
          ),
        ],
      ),
    );
  }
}

class _StationTimelineCard extends StatelessWidget {
  const _StationTimelineCard({
    required this.snapshot,
    required this.primary,
  });

  final TrackerSnapshot snapshot;
  final Color primary;

  @override
  Widget build(BuildContext context) {
    final activeId = snapshot.activeStation?.id;

    return Container(
      width: double.infinity,
      padding: AppSpacing.cardPadding,
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: AppRadius.xlAll,
        boxShadow: AppSpacing.floatingCardShadow,
      ),
      child: Column(
        children: List.generate(snapshot.stations.length, (index) {
          final station = snapshot.stations[index];
          final isLast = index == snapshot.stations.length - 1;
          final isActiveStation = station.id == activeId;
          return _StationTimelineItem(
            station: station,
            isActiveStation: isActiveStation,
            isLast: isLast,
            primary: primary,
          );
        }),
      ),
    );
  }
}

class _StationTimelineItem extends StatelessWidget {
  const _StationTimelineItem({
    required this.station,
    required this.isActiveStation,
    required this.isLast,
    required this.primary,
  });

  final BookingStation station;
  final bool isActiveStation;
  final bool isLast;
  final Color primary;

  @override
  Widget build(BuildContext context) {
    final bool isDone = station.status == StationStatus.done;
    final bool isSkipped = station.status == StationStatus.skipped;
    final bool isInProgress = station.status == StationStatus.inProgress;
    final bool isActiveWaiting =
        isActiveStation && station.status == StationStatus.waiting;
    final bool isUpcoming = !isDone && !isSkipped && !isInProgress && !isActiveWaiting;

    final IconData icon;
    final Color iconColor;
    final Color nodeBg;
    final String statusText;
    final Color statusColor;

    if (isDone) {
      icon = LucideIcons.check;
      iconColor = AppColors.textOnPrimary;
      nodeBg = AppColors.success;
      statusText = station.finishedAt != null
          ? 'Selesai • ${AppFormatters.time24(station.finishedAt!)}'
          : 'Selesai';
      statusColor = AppColors.successText;
    } else if (isSkipped) {
      icon = LucideIcons.skipForward;
      iconColor = AppColors.textSecondary;
      nodeBg = AppColors.surfaceMuted;
      statusText = 'Dilewati';
      statusColor = AppColors.textSecondary;
    } else if (isInProgress) {
      icon = LucideIcons.activity;
      iconColor = AppColors.textOnPrimary;
      nodeBg = primary;
      statusText = 'Sedang diperiksa';
      statusColor = primary;
    } else if (isActiveWaiting) {
      icon = LucideIcons.clock;
      iconColor = AppColors.statusWarningText;
      nodeBg = AppColors.statusWarningSoft;
      statusText = 'Menunggu';
      statusColor = AppColors.statusWarningText;
    } else {
      icon = LucideIcons.circleDot;
      iconColor = AppColors.textHint;
      nodeBg = AppColors.surfaceMuted;
      statusText = 'Berikutnya';
      statusColor = AppColors.textSecondary;
    }

    final titleColor =
        (isUpcoming || isSkipped) ? AppColors.textSecondary : AppColors.textPrimary;

    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            width: 32,
            child: Column(
              children: [
                Container(
                  width: 28,
                  height: 28,
                  decoration: BoxDecoration(
                    color: nodeBg,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    icon,
                    size: AppSpacing.iconSm,
                    color: iconColor,
                  ),
                ),
                if (!isLast)
                  Expanded(
                    child: Container(
                      width: 2,
                      margin: const EdgeInsets.symmetric(vertical: AppSpacing.xxs),
                      color: isDone ? AppColors.success : AppColors.border,
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Padding(
              padding: EdgeInsets.only(bottom: isLast ? 0 : AppSpacing.md),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${station.order}. ${station.stationName}',
                    style: AppTypography.body(
                      color: titleColor,
                      fontWeight: (isInProgress || isActiveWaiting)
                          ? FontWeight.w700
                          : FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xxs),
                  Text(
                    statusText,
                    style: AppTypography.number(
                      fontSize: 12,
                      color: statusColor,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xxs),
                  Text(
                    isUpcoming
                        ? '${station.room} • ± ${station.avgMinutes} menit'
                        : station.room,
                    style: AppTypography.number(
                      fontSize: 12,
                      fontWeight: FontWeight.w400,
                      color: isUpcoming
                          ? AppColors.textHint
                          : AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
