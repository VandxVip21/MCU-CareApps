import 'package:material_ui/material_ui.dart';

import '../constants/app_radius.dart';
import '../constants/app_spacing.dart';
import '../theme/app_colors.dart';
import '../theme/app_typography.dart';

/// Avatar lingkaran berisi inisial nama pasien (menggantikan foto profil).
class InitialsAvatar extends StatelessWidget {
  const InitialsAvatar({
    super.key,
    required this.name,
    this.size = AppSpacing.minTapTarget,
  });

  final String name;
  final double size;

  String get _initials {
    final parts = name
        .trim()
        .split(RegExp(r'\s+'))
        .where((p) => p.isNotEmpty)
        .toList();
    if (parts.isEmpty) return 'P';
    if (parts.length == 1) return parts.first[0].toUpperCase();
    return '${parts.first[0]}${parts[1][0]}'.toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    final primary = Theme.of(context).colorScheme.primary;
    final softBg = AppColors.containerFromPrimary(primary);

    return Semantics(
      label: 'Avatar profil $name',
      child: Container(
        width: size,
        height: size,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: softBg,
          borderRadius: AppRadius.pillAll,
          border: Border.all(
            color: primary.withValues(alpha: 0.2),
            width: 1,
          ),
        ),
        child: Text(
          _initials,
          style: AppTypography.body(
            color: primary,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }
}
