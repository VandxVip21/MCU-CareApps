import 'package:material_ui/material_ui.dart';

import '../constants/app_radius.dart';
import '../theme/app_colors.dart';

/// Kotak placeholder keadaan memuat (loading skeleton) berbasis token.
class SkeletonBox extends StatelessWidget {
  const SkeletonBox({
    super.key,
    this.width = double.infinity,
    required this.height,
    this.borderRadius = AppRadius.xlAll,
  });

  final double width;
  final double height;
  final BorderRadius borderRadius;

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: Container(
        width: width,
        height: height,
        decoration: BoxDecoration(
          color: AppColors.surfaceMuted,
          borderRadius: borderRadius,
        ),
      ),
    );
  }
}
