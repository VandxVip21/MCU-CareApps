import 'package:material_ui/material_ui.dart';

import '../constants/app_radius.dart';
import '../constants/app_spacing.dart';
import '../theme/app_colors.dart';
import '../theme/app_typography.dart';

/// Label kecil tidak mengganggu untuk menandai build Mode Demo (`DEMO_MODE=true`).
class DemoModeBadge extends StatelessWidget {
  const DemoModeBadge({super.key});

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Aplikasi berjalan dalam Mode Demo',
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.xs,
          vertical: AppSpacing.xxs,
        ),
        decoration: BoxDecoration(
          color: AppColors.statusWarningSoft,
          borderRadius: AppRadius.pillAll,
          border: Border.all(
            color: AppColors.statusWarning.withValues(alpha: 0.4),
            width: 1,
          ),
        ),
        child: Text(
          'MODE DEMO',
          style: AppTypography.label(
            fontWeight: FontWeight.w700,
            color: AppColors.statusWarningText,
          ).copyWith(fontSize: 11, letterSpacing: 0.4),
        ),
      ),
    );
  }
}
