import 'package:material_ui/material_ui.dart';

import '../constants/app_radius.dart';
import '../constants/app_spacing.dart';
import '../theme/app_colors.dart';
import '../theme/app_typography.dart';

enum AppButtonVariant { primary, outline }

/// Tombol terstandarisasi MCU-Care berbasis token.
///
/// - Varian: [AppButtonVariant.primary] dan [AppButtonVariant.outline]
/// - Tinggi tetap [AppSpacing.buttonHeight] (48 px) dengan radius [AppRadius.md]
/// - Mendukung loading indicator di dalam tombol, state disabled, dan aksi destruktif
class AppButton extends StatelessWidget {
  const AppButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.variant = AppButtonVariant.primary,
    this.isLoading = false,
    this.isDestructive = false,
    this.semanticLabel,
  });

  final String label;
  final VoidCallback? onPressed;
  final AppButtonVariant variant;
  final bool isLoading;
  final bool isDestructive;
  final String? semanticLabel;

  bool get _isDisabled => onPressed == null || isLoading;

  @override
  Widget build(BuildContext context) {
    final accentColor = isDestructive
        ? AppColors.error
        : Theme.of(context).colorScheme.primary;
    final spinnerColor = variant == AppButtonVariant.primary
        ? AppColors.textOnPrimary
        : accentColor;

    final Widget child = isLoading
        ? Semantics(
            label: semanticLabel ?? label,
            child: SizedBox(
              width: 18,
              height: 18,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                valueColor: AlwaysStoppedAnimation<Color>(spinnerColor),
              ),
            ),
          )
        : Text(
            label,
            semanticsLabel: semanticLabel,
            style: AppTypography.button(
              color: variant == AppButtonVariant.primary
                  ? AppColors.textOnPrimary
                  : (_isDisabled ? AppColors.textHint : accentColor),
            ),
          );

    if (variant == AppButtonVariant.outline) {
      return SizedBox(
        width: double.infinity,
        height: AppSpacing.buttonHeight,
        child: OutlinedButton(
          onPressed: _isDisabled ? null : onPressed,
          style: OutlinedButton.styleFrom(
            foregroundColor: accentColor,
            disabledForegroundColor: AppColors.textHint,
            minimumSize: const Size(double.infinity, AppSpacing.buttonHeight),
            side: BorderSide(
              color: _isDisabled ? AppColors.border : accentColor,
              width: 1.2,
            ),
            shape: const RoundedRectangleBorder(borderRadius: AppRadius.mdAll),
          ),
          child: child,
        ),
      );
    }

    return SizedBox(
      width: double.infinity,
      height: AppSpacing.buttonHeight,
      child: ElevatedButton(
        onPressed: _isDisabled ? null : onPressed,
        style: ElevatedButton.styleFrom(
          backgroundColor: accentColor,
          disabledBackgroundColor: accentColor.withValues(alpha: 0.45),
          foregroundColor: AppColors.textOnPrimary,
          disabledForegroundColor: AppColors.textOnPrimary,
          elevation: 0,
          shadowColor: Colors.transparent,
          minimumSize: const Size(double.infinity, AppSpacing.buttonHeight),
          shape: const RoundedRectangleBorder(borderRadius: AppRadius.mdAll),
        ),
        child: child,
      ),
    );
  }
}
