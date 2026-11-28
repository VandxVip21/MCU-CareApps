import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../constants/app_radius.dart';
import '../constants/app_spacing.dart';
import '../theme/app_colors.dart';
import '../theme/app_typography.dart';

/// Chip kode booking serbaguna dengan ikon salin.
///
/// - Tampilan visual: latar `primarySoft`, radius `md`, padding 12x6, teks `AppTypography.code`.
/// - Area sentuh memenuhi standar aksesibilitas minimum (`48x48`).
/// - Mengetuk chip menyalin kode ke clipboard dan menampilkan snackbar `"Kode disalin"`.
class BookingCodeChip extends StatelessWidget {
  const BookingCodeChip({
    super.key,
    required this.code,
  });

  final String code;

  Future<void> _handleCopy(BuildContext context) async {
    await Clipboard.setData(ClipboardData(text: code));
    if (!context.mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        const SnackBar(content: Text('Kode disalin')),
      );
  }

  @override
  Widget build(BuildContext context) {
    final primary = Theme.of(context).colorScheme.primary;
    final softBg = AppColors.softFromPrimary(primary);

    return Semantics(
      button: true,
      label: 'Kode booking $code, ketuk untuk menyalin',
      excludeSemantics: true,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: AppRadius.mdAll,
          onTap: () => _handleCopy(context),
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              minHeight: AppSpacing.minTapTarget,
              minWidth: AppSpacing.minTapTarget,
            ),
            child: Align(
              alignment: Alignment.center,
              widthFactor: 1,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.sm,
                  vertical: AppSpacing.labelGap,
                ),
                decoration: BoxDecoration(
                  color: softBg,
                  borderRadius: AppRadius.mdAll,
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      code,
                      style: AppTypography.code(color: primary),
                    ),
                    const SizedBox(width: AppSpacing.xs),
                    Icon(
                      LucideIcons.copy,
                      size: AppSpacing.iconSm,
                      color: primary,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
