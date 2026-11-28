import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../features/booking/models/booking_models.dart';
import '../../features/results/models/result_models.dart';
import '../constants/app_radius.dart';
import '../constants/app_spacing.dart';
import '../theme/app_colors.dart';
import '../theme/app_typography.dart';

enum StatusBadgeTone { primary, success, warning, error, info }

/// Pemetaan label & tone terpusat untuk [BookingStatus] agar tidak ditulis ulang di layar.
extension BookingStatusBadgeInfo on BookingStatus {
  String get label => switch (this) {
        BookingStatus.booked => 'Terjadwal',
        BookingStatus.checkedIn => 'Sudah Check-in',
        BookingStatus.inProgress => 'Sedang Diperiksa',
        BookingStatus.awaitingValidation => 'Menunggu Dokter',
        BookingStatus.published => 'Hasil Siap',
        BookingStatus.cancelled => 'Dibatalkan',
        BookingStatus.noShow => 'Tidak Hadir',
      };

  StatusBadgeTone get badgeTone => switch (this) {
        BookingStatus.booked => StatusBadgeTone.primary,
        BookingStatus.checkedIn => StatusBadgeTone.info,
        BookingStatus.inProgress => StatusBadgeTone.info,
        BookingStatus.awaitingValidation => StatusBadgeTone.warning,
        BookingStatus.published => StatusBadgeTone.success,
        BookingStatus.cancelled => StatusBadgeTone.error,
        BookingStatus.noShow => StatusBadgeTone.error,
      };
}

/// Pemetaan label & tone terpusat untuk [PaymentStatus].
extension PaymentStatusBadgeInfo on PaymentStatus {
  String get label => switch (this) {
        PaymentStatus.pending => 'Belum dibayar',
        PaymentStatus.paid => 'Lunas',
      };

  StatusBadgeTone get badgeTone => switch (this) {
        PaymentStatus.pending => StatusBadgeTone.warning,
        PaymentStatus.paid => StatusBadgeTone.success,
      };
}

/// Pemetaan label, ikon, dan tone terpusat untuk [ResultFlag].
extension ResultFlagBadgeInfo on ResultFlag {
  String get label => switch (this) {
        ResultFlag.normal => 'Normal',
        ResultFlag.low => 'Rendah',
        ResultFlag.high => 'Tinggi',
        ResultFlag.critical => 'Kritis',
      };

  IconData get icon => switch (this) {
        ResultFlag.normal => LucideIcons.check,
        ResultFlag.low => LucideIcons.arrowDown,
        ResultFlag.high => LucideIcons.arrowUp,
        ResultFlag.critical => LucideIcons.triangleAlert,
      };

  StatusBadgeTone get badgeTone => switch (this) {
        ResultFlag.normal => StatusBadgeTone.success,
        ResultFlag.low => StatusBadgeTone.info,
        ResultFlag.high => StatusBadgeTone.warning,
        ResultFlag.critical => StatusBadgeTone.error,
      };
}

/// Pemetaan label, ikon, dan tone terpusat untuk [FitnessStatus].
extension FitnessStatusBadgeInfo on FitnessStatus {
  String get label => switch (this) {
        FitnessStatus.fit => 'Fit',
        FitnessStatus.fitWithNote => 'Fit dengan Catatan',
        FitnessStatus.unfit => 'Tidak Fit',
      };

  IconData get icon => switch (this) {
        FitnessStatus.fit => LucideIcons.circleCheck,
        FitnessStatus.fitWithNote => LucideIcons.circleAlert,
        FitnessStatus.unfit => LucideIcons.circleX,
      };

  StatusBadgeTone get badgeTone => switch (this) {
        FitnessStatus.fit => StatusBadgeTone.success,
        FitnessStatus.fitWithNote => StatusBadgeTone.warning,
        FitnessStatus.unfit => StatusBadgeTone.error,
      };
}

/// Badge status pill dengan ikon opsional dan kontras tinggi berbasis token.
class StatusBadge extends StatelessWidget {
  const StatusBadge({
    super.key,
    required this.label,
    this.tone = StatusBadgeTone.primary,
    this.icon,
  });

  /// Factory terpusat untuk status booking MCU.
  factory StatusBadge.fromBookingStatus(
    BookingStatus status, {
    Key? key,
    IconData? icon,
  }) {
    return StatusBadge(
      key: key,
      label: status.label,
      tone: status.badgeTone,
      icon: icon,
    );
  }

  /// Factory terpusat untuk status pembayaran di klinik.
  factory StatusBadge.fromPaymentStatus(
    PaymentStatus status, {
    Key? key,
    IconData? icon,
  }) {
    return StatusBadge(
      key: key,
      label: status.label,
      tone: status.badgeTone,
      icon: icon,
    );
  }

  /// Factory terpusat untuk flag parameter hasil lab (selalu menyertakan ikon + teks).
  factory StatusBadge.fromResultFlag(
    ResultFlag flag, {
    Key? key,
  }) {
    return StatusBadge(
      key: key,
      label: flag.label,
      tone: flag.badgeTone,
      icon: flag.icon,
    );
  }

  /// Factory terpusat untuk kesimpulan kelayakan medis dokter (ikon + teks).
  factory StatusBadge.fromFitnessStatus(
    FitnessStatus status, {
    Key? key,
  }) {
    return StatusBadge(
      key: key,
      label: status.label,
      tone: status.badgeTone,
      icon: status.icon,
    );
  }

  final String label;
  final StatusBadgeTone tone;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final primary = Theme.of(context).colorScheme.primary;

    final (Color bg, Color fg) = switch (tone) {
      StatusBadgeTone.primary => (
          AppColors.softFromPrimary(primary),
          primary,
        ),
      StatusBadgeTone.success => (
          AppColors.successSoft,
          AppColors.successText,
        ),
      StatusBadgeTone.warning => (
          AppColors.statusWarningSoft,
          AppColors.statusWarningText,
        ),
      StatusBadgeTone.error => (
          AppColors.errorSoft,
          AppColors.error,
        ),
      StatusBadgeTone.info => (
          AppColors.statusInfoSoft,
          AppColors.statusInfoText,
        ),
    };

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.sm,
        vertical: AppSpacing.xxs,
      ),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: AppRadius.pillAll,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: AppSpacing.iconSm, color: fg),
            const SizedBox(width: AppSpacing.xxs),
          ],
          Text(
            label,
            style: AppTypography.label(
              color: fg,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}
