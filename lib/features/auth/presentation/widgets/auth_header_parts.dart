import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/constants/app_radius.dart';
import '../../../../core/constants/app_spacing.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';

/// Label teks kecil nama klinik aktif berwarna `primary` (tanpa logo)
/// yang tampil di bagian atas layar autentikasi.
class AuthClinicLabel extends StatelessWidget {
  const AuthClinicLabel({
    super.key,
    required this.displayName,
  });

  final String displayName;

  @override
  Widget build(BuildContext context) {
    final primary = Theme.of(context).colorScheme.primary;
    return Text(
      displayName,
      style: AppTypography.label(
        color: primary,
        fontWeight: FontWeight.w600,
      ),
    );
  }
}

/// Tombol panah kembali rata kiri dengan area sentuh minimal 48x48 px.
class AuthBackButton extends StatelessWidget {
  const AuthBackButton({
    super.key,
    required this.onPressed,
    this.tooltip = 'Kembali',
  });

  final VoidCallback? onPressed;
  final String tooltip;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.centerLeft,
      child: SizedBox(
        width: AppSpacing.minTapTarget,
        height: AppSpacing.minTapTarget,
        child: IconButton(
          tooltip: tooltip,
          padding: EdgeInsets.zero,
          alignment: Alignment.centerLeft,
          icon: const Icon(
            LucideIcons.arrowLeft,
            size: AppSpacing.lg,
            color: AppColors.textPrimary,
          ),
          onPressed: onPressed,
        ),
      ),
    );
  }
}

/// Banner pesan kesalahan atau informasi dengan kontras tinggi berbasis token.
class AuthStatusBanner extends StatelessWidget {
  const AuthStatusBanner({
    super.key,
    required this.message,
    this.isError = true,
  });

  final String message;
  final bool isError;

  @override
  Widget build(BuildContext context) {
    final fg = isError ? AppColors.error : AppColors.successText;
    final bg = isError ? AppColors.errorSoft : AppColors.successSoft;

    return Semantics(
      liveRegion: true,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(AppSpacing.sm),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: AppRadius.mdAll,
          border: Border.all(color: fg.withValues(alpha: 0.35), width: 1),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(
              isError ? LucideIcons.circleAlert : LucideIcons.circleCheck,
              size: AppSpacing.md,
              color: fg,
            ),
            const SizedBox(width: AppSpacing.xs),
            Expanded(
              child: Text(
                message,
                style: AppTypography.caption(
                  color: fg,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
