import 'package:material_ui/material_ui.dart';

import '../constants/app_radius.dart';
import '../constants/app_spacing.dart';
import '../theme/app_colors.dart';
import '../theme/app_typography.dart';

/// Chip pilihan serbaguna untuk deret tanggal maupun sesi jadwal booking.
///
/// Mendukung state: normal (unselected), selected (`primary`), dan disabled
/// (misal slot "Penuh"), serta baris keterangan sekunder ("Sisa N" / "Penuh").
class AppChip extends StatelessWidget {
  const AppChip({
    super.key,
    required this.label,
    this.subtitle,
    this.isSelected = false,
    this.enabled = true,
    this.subtitleHighlight = false,
    this.onTap,
  });

  final String label;
  final String? subtitle;
  final bool isSelected;
  final bool enabled;

  /// Menandai keterangan sisa kuota kecil dengan warna peringatan/perhatian.
  final bool subtitleHighlight;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final primary = Theme.of(context).colorScheme.primary;

    final Color bgColor = !enabled
        ? AppColors.surfaceMuted
        : isSelected
            ? primary
            : AppColors.surface;

    final Color borderColor = !enabled
        ? AppColors.border
        : isSelected
            ? primary
            : AppColors.border;

    final Color labelColor = !enabled
        ? AppColors.textHint
        : isSelected
            ? AppColors.textOnPrimary
            : AppColors.textPrimary;

    final Color subtitleColor = !enabled
        ? AppColors.textHint
        : isSelected
            ? AppColors.textOnPrimary.withValues(alpha: 0.9)
            : subtitleHighlight
                ? AppColors.statusWarningText
                : AppColors.textSecondary;

    return Semantics(
      button: true,
      selected: isSelected,
      enabled: enabled && onTap != null,
      label: subtitle != null ? '$label, $subtitle' : label,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: AppRadius.lgAll,
          onTap: enabled ? onTap : null,
          child: Container(
            constraints: const BoxConstraints(
              minHeight: AppSpacing.minTapTarget,
              minWidth: 72,
            ),
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.md,
              vertical: AppSpacing.xs,
            ),
            decoration: BoxDecoration(
              color: bgColor,
              borderRadius: AppRadius.lgAll,
              border: Border.all(color: borderColor, width: 1),
              boxShadow: isSelected ? AppSpacing.pillButtonShadow : const [],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  label,
                  style: AppTypography.body(
                    color: labelColor,
                    fontWeight: isSelected ? FontWeight.w700 : FontWeight.w600,
                  ),
                ),
                if (subtitle != null) ...[
                  const SizedBox(height: AppSpacing.xxs),
                  Text(
                    subtitle!,
                    style: AppTypography.caption(
                      color: subtitleColor,
                      fontWeight: subtitleHighlight || isSelected
                          ? FontWeight.w600
                          : FontWeight.w400,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
