import 'package:material_ui/material_ui.dart';

import '../constants/app_radius.dart';
import '../constants/app_spacing.dart';
import '../theme/app_colors.dart';
import '../theme/app_typography.dart';

/// Tile kategori berbentuk kotak membulat (`AppRadius.card` = 16 px) berwarna
/// `primary` dengan ikon putih di tengah dan label di bawahnya, mengikuti
/// ubin "Services" pada gambar referensi Home.
class CategoryTile extends StatelessWidget {
  const CategoryTile({
    super.key,
    required this.label,
    required this.icon,
    this.isSelected = false,
    this.enabled = true,
    this.onTap,
  });

  final String label;
  final IconData icon;
  final bool isSelected;
  final bool enabled;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final primary = Theme.of(context).colorScheme.primary;
    final bgColor = !enabled
        ? AppColors.surfaceMuted
        : isSelected
            ? AppColors.primaryDark
            : primary;
    final fgColor = !enabled ? AppColors.textHint : AppColors.textOnPrimary;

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
            width: 100,
            height: 88,
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.xs,
              vertical: AppSpacing.xs,
            ),
            decoration: BoxDecoration(
              color: bgColor,
              borderRadius: AppRadius.cardAll,
              border: isSelected
                  ? Border.all(color: AppColors.textPrimary, width: 1.5)
                  : null,
              boxShadow: enabled ? AppSpacing.pillButtonShadow : const [],
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(icon, size: 34, color: fgColor),
                const SizedBox(height: AppSpacing.labelGap),
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style: AppTypography.label(
                    color: fgColor,
                    fontWeight: FontWeight.w600,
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
