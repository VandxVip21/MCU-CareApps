import 'package:material_ui/material_ui.dart';

import '../constants/app_radius.dart';
import '../constants/app_spacing.dart';
import '../theme/app_colors.dart';
import '../theme/app_typography.dart';

/// Item tunggal di dalam [StatTrio].
class StatTrioItem {
  const StatTrioItem({
    required this.icon,
    required this.value,
    required this.label,
  });

  final IconData icon;
  final String value;
  final String label;
}

/// Kartu ringkasan 3 metrik sejajar (jumlah pos, estimasi durasi, puasa)
/// dengan gaya kartu melayang yang konsisten dengan Home.
class StatTrio extends StatelessWidget {
  const StatTrio({
    super.key,
    required this.first,
    required this.second,
    required this.third,
  });

  final StatTrioItem first;
  final StatTrioItem second;
  final StatTrioItem third;

  @override
  Widget build(BuildContext context) {
    final primary = Theme.of(context).colorScheme.primary;
    final softBg = AppColors.softFromPrimary(primary);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.sm,
        vertical: AppSpacing.md,
      ),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: AppRadius.xlAll,
        boxShadow: AppSpacing.floatingCardShadow,
      ),
      child: IntrinsicHeight(
        child: Row(
          children: [
            Expanded(
              child: _StatColumn(
                item: first,
                primary: primary,
                softBg: softBg,
              ),
            ),
            const VerticalDivider(
              width: 1,
              thickness: 1,
              color: AppColors.divider,
            ),
            Expanded(
              child: _StatColumn(
                item: second,
                primary: primary,
                softBg: softBg,
              ),
            ),
            const VerticalDivider(
              width: 1,
              thickness: 1,
              color: AppColors.divider,
            ),
            Expanded(
              child: _StatColumn(
                item: third,
                primary: primary,
                softBg: softBg,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _StatColumn extends StatelessWidget {
  const _StatColumn({
    required this.item,
    required this.primary,
    required this.softBg,
  });

  final StatTrioItem item;
  final Color primary;
  final Color softBg;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xs),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: softBg,
              borderRadius: AppRadius.lgAll,
            ),
            child: Icon(
              item.icon,
              size: AppSpacing.iconMd,
              color: primary,
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            item.value,
            textAlign: TextAlign.center,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTypography.body(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: AppSpacing.xxs),
          Text(
            item.label,
            textAlign: TextAlign.center,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTypography.caption(color: AppColors.textSecondary),
          ),
        ],
      ),
    );
  }
}
