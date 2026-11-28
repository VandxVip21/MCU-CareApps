import 'package:material_ui/material_ui.dart';

import '../constants/app_radius.dart';
import '../constants/app_spacing.dart';
import '../theme/app_colors.dart';
import '../theme/app_typography.dart';

/// Segmen dua pilihan `"Masuk | Daftar"` mengikuti Frame 1 referensi Figma:
/// latar abu lembut ([AppColors.surfaceMuted]), segmen aktif putih
/// ([AppColors.surface]) dengan bayangan tipis, tanpa animasi geser, dan
/// area sentuh minimum 48 px.
class AuthSegmentTabs extends StatelessWidget {
  const AuthSegmentTabs({
    super.key,
    required this.activeIndex,
    required this.onChanged,
  });

  /// `0` = Masuk, `1` = Daftar.
  final int activeIndex;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    final primary = Theme.of(context).colorScheme.primary;

    return Container(
      height: AppSpacing.minTapTarget,
      decoration: const BoxDecoration(
        color: AppColors.surfaceMuted,
        borderRadius: AppRadius.mdAll,
      ),
      child: Row(
        children: [
          Expanded(
            child: _SegmentItem(
              label: 'Masuk',
              isActive: activeIndex == 0,
              activeColor: primary,
              onTap: () {
                if (activeIndex != 0) onChanged(0);
              },
            ),
          ),
          Expanded(
            child: _SegmentItem(
              label: 'Daftar',
              isActive: activeIndex == 1,
              activeColor: primary,
              onTap: () {
                if (activeIndex != 1) onChanged(1);
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _SegmentItem extends StatelessWidget {
  const _SegmentItem({
    required this.label,
    required this.isActive,
    required this.activeColor,
    required this.onTap,
  });

  final String label;
  final bool isActive;
  final Color activeColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: isActive,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: AppRadius.mdAll,
          onTap: onTap,
          child: SizedBox(
            height: AppSpacing.minTapTarget,
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.segmentPadding),
              child: Container(
                alignment: Alignment.center,
                decoration: isActive
                    ? BoxDecoration(
                        color: AppColors.surface,
                        borderRadius: AppRadius.smAll,
                        boxShadow: AppSpacing.segmentActiveShadow,
                      )
                    : null,
                child: Text(
                  label,
                  style: AppTypography.body(
                    fontWeight: isActive ? FontWeight.w600 : FontWeight.w500,
                    color: isActive ? activeColor : AppColors.textSecondary,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
