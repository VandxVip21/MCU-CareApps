import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../constants/app_radius.dart';
import '../constants/app_spacing.dart';
import '../theme/app_colors.dart';
import '../theme/app_typography.dart';

/// Kartu paket MCU melayang (`AppRadius.xl` = 20 px, soft shadow) mengikuti
/// gaya kartu pada gambar referensi Home tanpa rating bintang:
/// - Kiri: kotak ikon membulat (`AppRadius.card`) menggantikan foto
/// - Tengah: nama paket, subjudul kategori, durasi + ikon jam, harga + harga coret
/// - Kanan bawah: tombol panah kotak membulat (`AppRadius.md`)
class PackageCard extends StatelessWidget {
  const PackageCard({
    super.key,
    required this.name,
    required this.subtitle,
    required this.durationLabel,
    required this.priceLabel,
    required this.icon,
    this.originalPriceLabel,
    this.enabled = true,
    this.onTap,
  });

  final String name;
  final String subtitle;
  final String durationLabel;
  final String priceLabel;
  final String? originalPriceLabel;
  final IconData icon;
  final bool enabled;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final primary = Theme.of(context).colorScheme.primary;
    final iconBg =
        enabled ? AppColors.softFromPrimary(primary) : AppColors.surfaceMuted;
    final iconColor = enabled ? primary : AppColors.textHint;

    return Semantics(
      button: true,
      enabled: enabled && onTap != null,
      label: '$name, $subtitle, $durationLabel, $priceLabel',
      child: Opacity(
        opacity: enabled ? 1.0 : 0.6,
        child: Container(
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: AppRadius.xlAll,
            boxShadow: AppSpacing.floatingCardShadow,
          ),
          child: Material(
            color: Colors.transparent,
            borderRadius: AppRadius.xlAll,
            child: InkWell(
              borderRadius: AppRadius.xlAll,
              onTap: enabled ? onTap : null,
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.md),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    // Kotak ikon kiri menggantikan foto
                    Container(
                      width: 80,
                      height: 80,
                      decoration: BoxDecoration(
                        color: iconBg,
                        borderRadius: AppRadius.cardAll,
                      ),
                      child: Icon(
                        icon,
                        size: AppSpacing.xxl,
                        color: iconColor,
                      ),
                    ),
                    const SizedBox(width: AppSpacing.md),

                    // Informasi paket + tombol panah kanan bawah
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTypography.body(
                              fontWeight: FontWeight.w700,
                              color: AppColors.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            subtitle,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTypography.caption(
                              color: AppColors.textSecondary,
                            ).copyWith(fontStyle: FontStyle.italic),
                          ),
                          const SizedBox(height: AppSpacing.labelGap),
                          Row(
                            children: [
                              const Icon(
                                LucideIcons.clock,
                                size: AppSpacing.iconSm,
                                color: AppColors.textSecondary,
                              ),
                              const SizedBox(width: AppSpacing.xxs),
                              Flexible(
                                child: Text(
                                  durationLabel,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: AppTypography.caption(
                                    color: AppColors.textPrimary,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: AppSpacing.labelGap),
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Expanded(
                                child: Wrap(
                                  crossAxisAlignment: WrapCrossAlignment.center,
                                  spacing: AppSpacing.xs,
                                  runSpacing: AppSpacing.xxs,
                                  children: [
                                    Text(
                                      priceLabel,
                                      style: AppTypography.number(
                                        fontSize: 14,
                                        color: enabled
                                            ? primary
                                            : AppColors.textSecondary,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                    if (originalPriceLabel != null)
                                      Text(
                                        originalPriceLabel!,
                                        style: AppTypography.number(
                                          fontSize: 12,
                                          fontWeight: FontWeight.w400,
                                          color: AppColors.textStrike,
                                        ).copyWith(
                                          decoration:
                                              TextDecoration.lineThrough,
                                          decorationColor: AppColors.textStrike,
                                        ),
                                      ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: AppSpacing.xs),
                              // Tombol panah kanan bawah sesuai gambar referensi
                              ExcludeSemantics(
                                child: Container(
                                  width: 34,
                                  height: 34,
                                  decoration: BoxDecoration(
                                    color: enabled
                                        ? AppColors.textPrimary
                                        : AppColors.border,
                                    borderRadius: AppRadius.mdAll,
                                  ),
                                  child: const Icon(
                                    LucideIcons.arrowRight,
                                    size: AppSpacing.iconMd,
                                    color: AppColors.textOnPrimary,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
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
