import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../constants/app_radius.dart';
import '../constants/app_spacing.dart';
import '../theme/app_colors.dart';
import '../theme/app_typography.dart';

/// Kolom pencarian melayang bergaya lembut sesuai gambar referensi Home.
class AppSearchField extends StatelessWidget {
  const AppSearchField({
    super.key,
    this.controller,
    this.hintText = 'Cari paket MCU...',
    this.onChanged,
    this.onSubmitted,
    this.onClear,
    this.enabled = true,
  });

  final TextEditingController? controller;
  final String hintText;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;
  final VoidCallback? onClear;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final primary = Theme.of(context).colorScheme.primary;
    final hasText = controller?.text.isNotEmpty ?? false;

    return Container(
      constraints: const BoxConstraints(minHeight: AppSpacing.inputHeight),
      decoration: BoxDecoration(
        color: enabled ? AppColors.surfaceSoft : AppColors.surfaceMuted,
        borderRadius: AppRadius.lgAll,
        boxShadow: enabled ? AppSpacing.floatingCardShadow : const [],
      ),
      child: TextField(
        controller: controller,
        enabled: enabled,
        onChanged: onChanged,
        onSubmitted: onSubmitted,
        textInputAction: TextInputAction.search,
        style: AppTypography.body(fontWeight: FontWeight.w500),
        decoration: InputDecoration(
          isDense: true,
          filled: true,
          fillColor: Colors.transparent,
          hintText: hintText,
          hintStyle: AppTypography.body(color: AppColors.textHint).copyWith(
            fontStyle: FontStyle.italic,
          ),
          contentPadding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.inputHorizontal,
            vertical: AppSpacing.inputVertical,
          ),
          prefixIcon: const Icon(
            LucideIcons.search,
            size: AppSpacing.lg,
            color: AppColors.textPrimary,
          ),
          prefixIconConstraints: const BoxConstraints(
            minWidth: AppSpacing.minTapTarget,
            minHeight: AppSpacing.inputHeight,
          ),
          suffixIcon: hasText && enabled
              ? IconButton(
                  tooltip: 'Hapus pencarian',
                  onPressed: () {
                    controller?.clear();
                    onClear?.call();
                    onChanged?.call('');
                  },
                  icon: const Icon(
                    LucideIcons.x,
                    size: AppSpacing.iconMd,
                    color: AppColors.textSecondary,
                  ),
                )
              : null,
          border: const OutlineInputBorder(
            borderRadius: AppRadius.lgAll,
            borderSide: BorderSide.none,
          ),
          enabledBorder: const OutlineInputBorder(
            borderRadius: AppRadius.lgAll,
            borderSide: BorderSide.none,
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: AppRadius.lgAll,
            borderSide: BorderSide(color: primary, width: 1.2),
          ),
        ),
      ),
    );
  }
}
