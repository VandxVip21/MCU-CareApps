import 'package:flutter/foundation.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../../core/config/app_config.dart';
import '../../../../core/constants/app_radius.dart';
import '../../../../core/constants/app_spacing.dart';
import '../../../../core/router/app_routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/demo_mode_badge.dart';
import '../../../../core/widgets/initials_avatar.dart';
import '../../../auth/providers/auth_provider.dart';
import '../../../booking/providers/booking_provider.dart';
import '../../../clinic/providers/facility_provider.dart';
import '../../../home/providers/notification_provider.dart';
import '../../utils/app_version_reader.dart';
import '../../utils/contact_launcher.dart';

/// Layar Profil Pasien (`/profile`, di luar shell navigasi bawah).
///
/// Dibuka dengan mengetuk avatar inisial di Beranda.
/// Menampilkan data diri hanya baca (NIK & WhatsApp tersamarkan), Keamanan,
/// Notifikasi, info Klinik + kontak CS, Bantuan & Legal, Keluar, dan Hapus Akun.
class ProfileScreen extends StatefulWidget {
  const ProfileScreen({
    super.key,
    this.demoMode = AppConfig.isDemoMode,
  });

  final bool demoMode;

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  // TEKS CONTOH — wajib diverifikasi oleh klinik sebelum produksi.
  static const String _identityEditHint =
      'Untuk mengubah data identitas, hubungi klinik.';

  String _versionLabel = 'v1.0.0';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadVersion());
  }

  Future<void> _loadVersion() async {
    final reader = context.read<AppVersionReader>();
    final label = await reader.getVersionLabel();
    if (!mounted) return;
    setState(() => _versionLabel = label);
  }

  void _handleBack() {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(AppRoutes.home);
    }
  }

  Future<void> _launchContact({
    required Uri uri,
    required String failureMessage,
  }) async {
    final launcher = context.read<ContactLauncher>();
    final ok = await launcher.launchExternal(uri);
    if (!ok && mounted) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(failureMessage)));
    }
  }

  Future<void> _confirmSwitchClinic() async {
    final confirmed = await _showConfirmBottomSheet(
      title: 'Ganti Klinik?',
      message: 'Anda akan keluar dari akun ini untuk memilih klinik lain.',
      confirmLabel: 'Ganti Klinik',
    );
    if (confirmed != true || !mounted) return;

    final authProvider = context.read<AuthProvider>();
    final bookingProvider = context.read<BookingProvider>();
    final notificationProvider = context.read<NotificationProvider>();
    final facilityProvider = context.read<FacilityProvider>();

    await bookingProvider.clearLocalUserData();
    notificationProvider.clearLocalState();
    await authProvider.logout();
    await facilityProvider.clear();

    if (mounted) {
      context.go(AppRoutes.selectClinic);
    }
  }

  Future<void> _confirmLogout() async {
    final confirmed = await _showConfirmBottomSheet(
      title: 'Keluar dari Akun?',
      message:
          'Anda perlu memasukkan kembali NIK atau Nomor WhatsApp serta PIN saat masuk nanti.',
      confirmLabel: 'Keluar',
    );
    if (confirmed != true || !mounted) return;

    final authProvider = context.read<AuthProvider>();
    final bookingProvider = context.read<BookingProvider>();
    final notificationProvider = context.read<NotificationProvider>();

    await bookingProvider.clearLocalUserData();
    notificationProvider.clearLocalState();
    await authProvider.logout();

    if (mounted) {
      context.go(AppRoutes.login);
    }
  }

  Future<bool?> _showConfirmBottomSheet({
    required String title,
    required String message,
    required String confirmLabel,
  }) {
    return showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(AppRadius.xl),
        ),
      ),
      builder: (sheetContext) {
        return SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.screenHorizontal,
              AppSpacing.lg,
              AppSpacing.screenHorizontal,
              AppSpacing.xl,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: AppTypography.title()),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  message,
                  style: AppTypography.body(color: AppColors.textSecondary),
                ),
                const SizedBox(height: AppSpacing.lg),
                AppButton(
                  label: confirmLabel,
                  onPressed: () => Navigator.of(sheetContext).pop(true),
                ),
                const SizedBox(height: AppSpacing.sm),
                AppButton(
                  label: 'Batal',
                  variant: AppButtonVariant.outline,
                  onPressed: () => Navigator.of(sheetContext).pop(false),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final primary = Theme.of(context).colorScheme.primary;
    final patient = context.watch<AuthProvider>().currentPatient;
    final facility = context.watch<FacilityProvider>().activeFacility;
    final unreadCount = context.watch<NotificationProvider>().unreadCount;

    final dobFormatted = patient != null
        ? DateFormat('d MMMM yyyy', 'id_ID').format(patient.dob)
        : '-';
    final clinicPhone = facility?.phone ?? '';

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          children: [
            // Top bar tetap di atas agar tombol kembali & judul selalu mudah dijangkau
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.screenHorizontal,
                AppSpacing.sm,
                AppSpacing.screenHorizontal,
                AppSpacing.xs,
              ),
              child: Row(
                children: [
                  SizedBox(
                    width: AppSpacing.minTapTarget,
                    height: AppSpacing.minTapTarget,
                    child: IconButton(
                      tooltip: 'Kembali',
                      padding: EdgeInsets.zero,
                      alignment: Alignment.centerLeft,
                      onPressed: _handleBack,
                      icon: const Icon(
                        LucideIcons.arrowLeft,
                        size: AppSpacing.lg,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ),
                  Expanded(
                    child: Text('Profil', style: AppTypography.title()),
                  ),
                  if (widget.demoMode) const DemoModeBadge(),
                ],
              ),
            ),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.screenHorizontal,
                  AppSpacing.xs,
                  AppSpacing.screenHorizontal,
                  AppSpacing.xl,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [

              // a. Header profil: avatar inisial, nama, nama klinik
              Container(
                width: double.infinity,
                padding: AppSpacing.cardPadding,
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: AppRadius.xlAll,
                  boxShadow: AppSpacing.floatingCardShadow,
                ),
                child: Row(
                  children: [
                    InitialsAvatar(
                      name: patient?.name ?? 'Pasien',
                      size: 56,
                    ),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            patient?.name ?? 'Pasien',
                            style: AppTypography.sectionTitle(),
                          ),
                          const SizedBox(height: AppSpacing.xxs),
                          Text(
                            facility?.displayName ?? 'MCU-Care',
                            style: AppTypography.caption(
                              color: primary,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.lg),

              // b. Data Diri (hanya baca)
              _SectionCard(
                title: 'Data Diri',
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _ReadOnlyInfoRow(
                      label: 'Nama',
                      value: patient?.name ?? '-',
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    _ReadOnlyInfoRow(
                      label: 'NIK',
                      value: formatNikMasked(patient?.nik ?? '-'),
                      isNumeric: true,
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    _ReadOnlyInfoRow(
                      label: 'Tanggal Lahir',
                      value: dobFormatted,
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    _ReadOnlyInfoRow(
                      label: 'Jenis Kelamin',
                      value: patient?.gender.label ?? '-',
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    _ReadOnlyInfoRow(
                      label: 'Nomor WhatsApp',
                      value: formatPhoneMasked(patient?.phone ?? '-'),
                      isNumeric: true,
                    ),
                    const SizedBox(height: AppSpacing.md),
                    const Divider(),
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      _identityEditHint,
                      style: AppTypography.caption(
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.md),

              // c. Keamanan
              _SectionCard(
                title: 'Keamanan',
                child: _ProfileActionRow(
                  icon: LucideIcons.lockKeyhole,
                  label: 'Ubah PIN',
                  onTap: () => context.push(AppRoutes.changePin),
                ),
              ),
              const SizedBox(height: AppSpacing.md),

              // d. Notifikasi
              _SectionCard(
                title: 'Notifikasi',
                child: _ProfileActionRow(
                  icon: LucideIcons.bell,
                  label: 'Notifikasi',
                  trailing: unreadCount > 0
                      ? Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppSpacing.sm,
                            vertical: AppSpacing.xxs,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.softFromPrimary(primary),
                            borderRadius: AppRadius.pillAll,
                          ),
                          child: Text(
                            '$unreadCount belum dibaca',
                            style: AppTypography.label(
                              color: primary,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        )
                      : null,
                  onTap: () => context.push(AppRoutes.notifications),
                ),
              ),
              const SizedBox(height: AppSpacing.md),

              // e. Klinik
              _SectionCard(
                title: 'Klinik',
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      facility?.name ?? '-',
                      style: AppTypography.body(fontWeight: FontWeight.w600),
                    ),
                    if (clinicPhone.isNotEmpty) ...[
                      const SizedBox(height: AppSpacing.xxs),
                      Text(
                        'Kontak CS: $clinicPhone',
                        style: AppTypography.caption(
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                    const SizedBox(height: AppSpacing.md),
                    AppButton(
                      label: 'Hubungi Klinik',
                      semanticLabel: 'Hubungi Klinik melalui telepon',
                      onPressed: clinicPhone.isEmpty
                          ? null
                          : () => _launchContact(
                                uri: buildPhoneCallUri(clinicPhone),
                                failureMessage:
                                    'Tidak dapat membuka aplikasi telepon.',
                              ),
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    AppButton(
                      label: 'WhatsApp',
                      semanticLabel: 'Hubungi Klinik melalui WhatsApp',
                      variant: AppButtonVariant.outline,
                      onPressed: clinicPhone.isEmpty
                          ? null
                          : () => _launchContact(
                                uri: buildWhatsAppUri(clinicPhone),
                                failureMessage:
                                    'Tidak dapat membuka WhatsApp.',
                              ),
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    const Divider(),
                    _ProfileActionRow(
                      icon: LucideIcons.building2,
                      label: 'Ganti klinik',
                      onTap: _confirmSwitchClinic,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.md),

              // f. Bantuan dan Legal
              _SectionCard(
                title: 'Bantuan dan Legal',
                child: Column(
                  children: [
                    _ProfileActionRow(
                      icon: LucideIcons.fileText,
                      label: 'Syarat & Ketentuan',
                      onTap: () => context.push(AppRoutes.terms),
                    ),
                    const Divider(),
                    _ProfileActionRow(
                      icon: LucideIcons.shieldCheck,
                      label: 'Kebijakan Privasi',
                      onTap: () => context.push(AppRoutes.privacy),
                    ),
                    const Divider(),
                    GestureDetector(
                      onLongPress: kDebugMode
                          ? () => context.push(AppRoutes.devTools)
                          : null,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          vertical: AppSpacing.sm,
                        ),
                        child: Row(
                          children: [
                            const Icon(
                              LucideIcons.info,
                              size: AppSpacing.iconMd,
                              color: AppColors.textSecondary,
                            ),
                            const SizedBox(width: AppSpacing.sm),
                            Expanded(
                              child: Text(
                                'Versi Aplikasi',
                                style: AppTypography.body(),
                              ),
                            ),
                            Text(
                              _versionLabel,
                              style: AppTypography.number(
                                fontSize: 13,
                                fontWeight: FontWeight.w500,
                                color: AppColors.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    if (widget.demoMode) ...[
                      const Divider(),
                      _ProfileActionRow(
                        icon: LucideIcons.play,
                        label: 'Panel Demo',
                        onTap: () => context.push(AppRoutes.demoTools),
                      ),
                    ],
                    if (kDebugMode && AppConfig.showDevToolsInProfile) ...[
                      const Divider(),
                      _ProfileActionRow(
                        icon: LucideIcons.wrench,
                        label: 'Alat Pengembang',
                        onTap: () => context.push(AppRoutes.devTools),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.lg),

              // g. Tombol Keluar (outline) dengan konfirmasi
              AppButton(
                label: 'Keluar',
                variant: AppButtonVariant.outline,
                onPressed: _confirmLogout,
              ),
              const SizedBox(height: AppSpacing.md),

              // h. Tautan teks Hapus Akun di bagian paling bawah
              Center(
                child: TextButton(
                  style: TextButton.styleFrom(
                    minimumSize: const Size(
                      AppSpacing.minTapTarget,
                      AppSpacing.minTapTarget,
                    ),
                    foregroundColor: AppColors.error,
                  ),
                  onPressed: () => context.push(AppRoutes.deleteAccount),
                  child: Text(
                    'Hapus Akun',
                    style: AppTypography.body(
                      color: AppColors.error,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
          ],
        ),
      ),
    );
  }
}

class _SectionCard extends StatelessWidget {
  const _SectionCard({
    required this.title,
    required this.child,
  });

  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: AppSpacing.cardPadding,
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: AppRadius.xlAll,
        boxShadow: AppSpacing.floatingCardShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: AppTypography.label(
              color: AppColors.textSecondary,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          child,
        ],
      ),
    );
  }
}

class _ReadOnlyInfoRow extends StatelessWidget {
  const _ReadOnlyInfoRow({
    required this.label,
    required this.value,
    this.isNumeric = false,
  });

  final String label;
  final String value;
  final bool isNumeric;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: AppTypography.body(color: AppColors.textSecondary),
        ),
        const SizedBox(width: AppSpacing.md),
        Expanded(
          child: Text(
            value,
            textAlign: TextAlign.right,
            style: isNumeric
                ? AppTypography.number(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  )
                : AppTypography.body(fontWeight: FontWeight.w600),
          ),
        ),
      ],
    );
  }
}

class _ProfileActionRow extends StatelessWidget {
  const _ProfileActionRow({
    required this.icon,
    required this.label,
    required this.onTap,
    this.trailing,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: AppRadius.mdAll,
        onTap: onTap,
        child: Container(
          constraints: const BoxConstraints(
            minHeight: AppSpacing.minTapTarget,
          ),
          padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
          child: Row(
            children: [
              Icon(
                icon,
                size: AppSpacing.iconMd,
                color: AppColors.textSecondary,
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Text(
                  label,
                  style: AppTypography.body(fontWeight: FontWeight.w500),
                ),
              ),
              if (trailing != null) ...[
                trailing!,
                const SizedBox(width: AppSpacing.xs),
              ],
              const Icon(
                LucideIcons.chevronRight,
                size: AppSpacing.iconMd,
                color: AppColors.textSecondary,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
