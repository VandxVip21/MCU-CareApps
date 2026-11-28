import 'package:material_ui/material_ui.dart';

import '../constants/app_radius.dart';
import '../constants/app_spacing.dart';
import '../theme/app_colors.dart';
import '../theme/app_typography.dart';

/// Tile kategori layanan MCU berbentuk kartu kompak (`AppRadius.card` = 16 px)
/// dengan lencana ikon lembut dan label satu baris yang tidak pernah terpotong.
class CategoryTile extends StatelessWidget {
  const CategoryTile({
    super.key,
    required this.label,
    required this.icon,
    this.isSelected = false,
    this.enabled = true,
    this.expand = false,
    this.onTap,
  });

  final String label;
  final IconData icon;
  final bool isSelected;
  final bool enabled;
  final bool expand;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final primary = Theme.of(context).colorScheme.primary;
    final cardBg = !enabled
        ? AppColors.surfaceMuted
        : isSelected
            ? primary
            : AppColors.surface;
    final badgeBg = !enabled
        ? AppColors.border.withValues(alpha: 0.5)
        : isSelected
            ? Colors.white.withValues(alpha: 0.2)
            : AppColors.softFromPrimary(primary);
    final iconColor = !enabled
        ? AppColors.textHint
        : isSelected
            ? AppColors.textOnPrimary
            : primary;
    final labelColor = !enabled
        ? AppColors.textHint
        : isSelected
            ? AppColors.textOnPrimary
            : AppColors.textPrimary;

    return Semantics(
      button: true,
      selected: isSelected,
      enabled: enabled && onTap != null,
      label: 'Kategori $label',
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: AppRadius.cardAll,
          onTap: enabled ? onTap : null,
          child: Container(
            width: expand ? double.infinity : 92,
            height: 80,
            padding: const EdgeInsets.symmetric(
              horizontal: 6,
              vertical: AppSpacing.xs,
            ),
            decoration: BoxDecoration(
              color: cardBg,
              borderRadius: AppRadius.cardAll,
              border: Border.all(
                color: isSelected ? primary : AppColors.border,
                width: isSelected ? 1.5 : 1,
              ),
              boxShadow: enabled ? AppSpacing.floatingCardShadow : const [],
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color: badgeBg,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(icon, size: 20, color: iconColor),
                ),
                const SizedBox(height: 6),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    label,
                    maxLines: 1,
                    textAlign: TextAlign.center,
                    style: AppTypography.label(
                      color: labelColor,
                      fontWeight: FontWeight.w600,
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
}
