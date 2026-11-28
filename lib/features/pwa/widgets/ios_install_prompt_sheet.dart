import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/constants/app_spacing.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/widgets/app_button.dart';
import '../utils/ios_install_detector.dart';

/// Bottom sheet panduan pemasangan PWA di Safari iPhone.
///
/// Tampil maksimal sekali per perangkat sebelum pasien masuk (di layar
/// Pilih Klinik atau Masuk), dan hanya ketika pengguna memakai Safari di iOS
/// serta belum memasang aplikasi ke Layar Utama.
class IosInstallPromptSheet extends StatelessWidget {
  const IosInstallPromptSheet({super.key});

  static const String dismissedPrefsKey =
      'mcu_care_ios_install_prompt_dismissed_v1';

  /// Override untuk pengujian unit/widget agar tidak bergantung pada browser nyata.
  @visibleForTesting
  static bool Function()? eligibilityCheckerOverride;

  static bool _isShowing = false;

  @visibleForTesting
  static void resetTestState() {
    _isShowing = false;
    eligibilityCheckerOverride = null;
  }

  /// Menampilkan bottom sheet bila memenuhi syarat dan belum pernah ditutup.
  static Future<void> maybeShow(BuildContext context) async {
    if (_isShowing || !context.mounted) return;

    final checker = eligibilityCheckerOverride ?? isIosSafariInstallEligible;
    if (!checker()) return;

    final prefs = await SharedPreferences.getInstance();
    if (!context.mounted) return;
    if (prefs.getBool(dismissedPrefsKey) ?? false) return;

    _isShowing = true;
    await prefs.setBool(dismissedPrefsKey, true);

    try {
      if (!context.mounted) return;
      await showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        backgroundColor: AppColors.surface,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(AppSpacing.radiusXl),
          ),
        ),
        builder: (sheetContext) => const IosInstallPromptSheet(),
      );
    } finally {
      _isShowing = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final primary = Theme.of(context).colorScheme.primary;
    final bottomInset = MediaQuery.viewPaddingOf(context).bottom;

    return SafeArea(
      top: false,
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          AppSpacing.screenHorizontal,
          AppSpacing.sm,
          AppSpacing.screenHorizontal,
          bottomInset > 0 ? AppSpacing.md : AppSpacing.lg,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                margin: const EdgeInsets.only(bottom: AppSpacing.md),
                decoration: BoxDecoration(
                  color: AppColors.border,
                  borderRadius: BorderRadius.circular(AppSpacing.radiusPill),
                ),
              ),
            ),
            Row(
              children: [
                Image.asset(
                  'assets/icons/app_icon.png',
                  width: 44,
                  height: 44,
                  excludeFromSemantics: true,
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Text(
                    'Pasang MCU-Care di iPhone',
                    style: AppTypography.title(),
                  ),
                ),
                SizedBox(
                  width: AppSpacing.minTapTarget,
                  height: AppSpacing.minTapTarget,
                  child: IconButton(
                    tooltip: 'Tutup panduan',
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(
                      LucideIcons.x,
                      size: AppSpacing.lg,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            const _InstallStepTile(
              stepNumber: '1',
              icon: LucideIcons.share,
              text: 'Ketuk tombol Bagikan di bar bawah Safari.',
            ),
            const SizedBox(height: AppSpacing.sm),
            const _InstallStepTile(
              stepNumber: '2',
              icon: LucideIcons.squarePlus,
              text: 'Pilih "Tambahkan ke Layar Utama".',
            ),
            const SizedBox(height: AppSpacing.sm),
            const _InstallStepTile(
              stepNumber: '3',
              icon: LucideIcons.circleCheck,
              text: 'Ketuk Tambah di pojok kanan atas.',
            ),
            const SizedBox(height: AppSpacing.md),
            Container(
              padding: const EdgeInsets.all(AppSpacing.sm),
              decoration: BoxDecoration(
                color: primary.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
                border: Border.all(color: primary.withValues(alpha: 0.24)),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    LucideIcons.info,
                    size: AppSpacing.md,
                    color: primary,
                  ),
                  const SizedBox(width: AppSpacing.xs),
                  Expanded(
                    child: Text(
                      'Pasang sebelum masuk agar tidak perlu masuk dua kali.',
                      style: AppTypography.body(color: AppColors.textPrimary),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            AppButton(
              label: 'Mengerti',
              onPressed: () => Navigator.of(context).pop(),
            ),
          ],
        ),
      ),
    );
  }
}

class _InstallStepTile extends StatelessWidget {
  const _InstallStepTile({
    required this.stepNumber,
    required this.icon,
    required this.text,
  });

  final String stepNumber;
  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    final primary = Theme.of(context).colorScheme.primary;

    return Semantics(
      container: true,
      label: 'Langkah $stepNumber: $text',
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: AppColors.background,
              borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
              border: Border.all(color: AppColors.border),
            ),
            child: Icon(icon, size: AppSpacing.md, color: primary),
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Text(
              '$stepNumber. $text',
              style: AppTypography.body(),
            ),
          ),
        ],
      ),
    );
  }
}
