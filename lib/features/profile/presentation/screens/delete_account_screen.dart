import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../../core/constants/app_radius.dart';
import '../../../../core/constants/app_spacing.dart';
import '../../../../core/router/app_routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/utils/app_clock.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../auth/models/auth_exceptions.dart';
import '../../../auth/providers/auth_provider.dart';
import '../../../booking/providers/booking_provider.dart';
import '../../../home/providers/notification_provider.dart';

/// Layar Hapus Akun (`/profile/delete-account`, di luar shell navigasi bawah).
///
/// Sesuai ERD H.5:
/// - Akun ditandai `deleted_at` dan data pribadi dianonimkan.
/// - Rekam hasil MCU mengikuti masa simpan yang ditetapkan klinik.
/// - Ditolak bila masih terdapat booking yang memblokir (`booked`,
///   `checked_in`, `in_progress`, `awaiting_validation`).
// Rilis Play Store juga mewajibkan jalur permintaan hapus akun lewat web;
// disiapkan di tahap backend.
class DeleteAccountScreen extends StatefulWidget {
  const DeleteAccountScreen({super.key});

  @override
  State<DeleteAccountScreen> createState() => _DeleteAccountScreenState();
}

class _DeleteAccountScreenState extends State<DeleteAccountScreen> {
  // TEKS CONTOH — wajib diverifikasi oleh klinik sebelum produksi.
  static const List<String> _deletionExplanationBullets = [
    'Akun Anda akan dinonaktifkan dan data pribadi Anda akan dianonimkan.',
    'Rekam hasil Medical Check-Up mengikuti masa simpan yang ditetapkan klinik dan tidak langsung dihapus.',
    'Tindakan ini bersifat permanen dan tidak dapat dibatalkan.',
  ];

  final _pinController = TextEditingController();
  bool _obscurePin = true;
  bool _understood = false;
  bool _isSubmitting = false;
  String? _errorMessage;

  bool get _canSubmit =>
      !_isSubmitting &&
      _understood &&
      _pinController.text.trim().length == 6;

  @override
  void dispose() {
    _pinController.dispose();
    super.dispose();
  }

  void _handleBack() {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(AppRoutes.profile);
    }
  }

  Future<void> _handleDeleteAccount() async {
    if (!_canSubmit) return;
    FocusScope.of(context).unfocus();
    setState(() {
      _errorMessage = null;
      _isSubmitting = true;
    });

    final bookingProvider = context.read<BookingProvider>();
    final notificationProvider = context.read<NotificationProvider>();
    final authProvider = context.read<AuthProvider>();
    final hasBlocking = bookingProvider.blockingBooking != null;

    try {
      await authProvider.deleteAccount(
        pin: _pinController.text.trim(),
        hasBlockingBooking: hasBlocking,
        onClearLocalUserData: () async {
          await bookingProvider.clearLocalUserData();
          notificationProvider.clearLocalState();
        },
      );
      if (!mounted) return;
      context.go(AppRoutes.login, extra: 'Akun telah dihapus');
    } on ActiveBookingBlockingDeletionException catch (e) {
      if (!mounted) return;
      setState(() => _errorMessage = e.message);
    } on WrongPinException catch (e) {
      if (!mounted) return;
      setState(() => _errorMessage = e.message);
    } on AccountLockedException catch (e) {
      if (!mounted) return;
      final now = context.read<AppClock>()();
      setState(() => _errorMessage = e.message(now));
    } catch (_) {
      if (!mounted) return;
      setState(
        () => _errorMessage = 'Gagal menghapus akun. Silakan coba lagi.',
      );
    } finally {
      if (mounted) {
        setState(() => _isSubmitting = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final blockingBooking = context.watch<BookingProvider>().blockingBooking;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.screenHorizontal,
            AppSpacing.sm,
            AppSpacing.screenHorizontal,
            AppSpacing.xl,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  SizedBox(
                    width: AppSpacing.minTapTarget,
                    height: AppSpacing.minTapTarget,
                    child: IconButton(
                      tooltip: 'Kembali',
                      padding: EdgeInsets.zero,
                      alignment: Alignment.centerLeft,
                      onPressed: _isSubmitting ? null : _handleBack,
                      icon: const Icon(
                        LucideIcons.arrowLeft,
                        size: AppSpacing.lg,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ),
                  Text('Hapus Akun', style: AppTypography.title()),
                ],
              ),
              const SizedBox(height: AppSpacing.md),
              if (blockingBooking != null)
                _buildBlockedState()
              else
                _buildDeletionForm(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildBlockedState() {
    return Container(
      width: double.infinity,
      padding: AppSpacing.cardPadding,
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: AppRadius.xlAll,
        border: Border.all(
          color: AppColors.statusWarningText.withValues(alpha: 0.35),
        ),
        boxShadow: AppSpacing.floatingCardShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: AppColors.statusWarningSoft,
              borderRadius: AppRadius.lgAll,
            ),
            child: const Icon(
              LucideIcons.calendarClock,
              size: AppSpacing.lg,
              color: AppColors.statusWarningText,
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          Text(
            'Hapus Akun Belum Tersedia',
            style: AppTypography.sectionTitle(),
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            'Selesaikan atau batalkan booking aktif terlebih dahulu',
            style: AppTypography.body(color: AppColors.textSecondary),
          ),
          const SizedBox(height: AppSpacing.lg),
          AppButton(
            label: 'Buka E-Tiket',
            onPressed: () => context.go(AppRoutes.booking),
          ),
          const SizedBox(height: AppSpacing.sm),
          AppButton(
            label: 'Kembali',
            variant: AppButtonVariant.outline,
            onPressed: _handleBack,
          ),
        ],
      ),
    );
  }

  Widget _buildDeletionForm() {
    final pinFormatters = <TextInputFormatter>[
      FilteringTextInputFormatter.digitsOnly,
      LengthLimitingTextInputFormatter(6),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Penjelasan konsekuensi penghapusan akun
        Container(
          width: double.infinity,
          padding: AppSpacing.cardPadding,
          decoration: BoxDecoration(
            color: AppColors.errorSoft,
            borderRadius: AppRadius.xlAll,
            border: Border.all(
              color: AppColors.error.withValues(alpha: 0.3),
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(
                    LucideIcons.triangleAlert,
                    size: AppSpacing.iconMd,
                    color: AppColors.error,
                  ),
                  const SizedBox(width: AppSpacing.xs),
                  Expanded(
                    child: Text(
                      'Perhatikan Sebelum Menghapus Akun',
                      style: AppTypography.title(color: AppColors.error),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.sm),
              for (final point in _deletionExplanationBullets) ...[
                Padding(
                  padding: const EdgeInsets.only(bottom: AppSpacing.xs),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        width: 6,
                        height: 6,
                        margin: const EdgeInsets.only(top: 7, right: 10),
                        decoration: const BoxDecoration(
                          color: AppColors.error,
                          shape: BoxShape.circle,
                        ),
                      ),
                      Expanded(
                        child: Text(
                          point,
                          style: AppTypography.body(color: AppColors.textPrimary),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.lg),

        if (_errorMessage != null) ...[
          Semantics(
            container: true,
            liveRegion: true,
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.all(AppSpacing.md),
              decoration: BoxDecoration(
                color: AppColors.errorSoft,
                borderRadius: AppRadius.lgAll,
                border: Border.all(
                  color: AppColors.error.withValues(alpha: 0.35),
                ),
              ),
              child: Text(
                _errorMessage!,
                style: AppTypography.body(
                  color: AppColors.error,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.md),
        ],

        AppTextField(
          label: 'PIN Akun',
          controller: _pinController,
          hintText: 'Masukkan 6 digit PIN Anda',
          keyboardType: TextInputType.number,
          textInputAction: TextInputAction.done,
          inputFormatters: pinFormatters,
          obscureText: _obscurePin,
          enableSuggestions: false,
          autocorrect: false,
          onChanged: (_) => setState(() {}),
          suffixIcon: IconButton(
            tooltip: _obscurePin ? 'Tampilkan PIN' : 'Sembunyikan PIN',
            onPressed: () => setState(() => _obscurePin = !_obscurePin),
            icon: Icon(
              _obscurePin ? LucideIcons.eye : LucideIcons.eyeOff,
              size: AppSpacing.iconMd,
              color: AppColors.textSecondary,
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.md),

        Material(
          color: AppColors.surface,
          borderRadius: AppRadius.lgAll,
          child: CheckboxListTile(
            value: _understood,
            onChanged: _isSubmitting
                ? null
                : (value) => setState(() => _understood = value ?? false),
            controlAffinity: ListTileControlAffinity.leading,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.xs,
              vertical: AppSpacing.xxs,
            ),
            shape: const RoundedRectangleBorder(
              borderRadius: AppRadius.lgAll,
              side: BorderSide(color: AppColors.border),
            ),
            title: Text(
              'Saya memahami bahwa akun tidak dapat dipulihkan',
              style: AppTypography.body(),
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.lg),

        AppButton(
          label: 'Hapus Akun Saya',
          isDestructive: true,
          isLoading: _isSubmitting,
          onPressed: _canSubmit ? _handleDeleteAccount : null,
        ),
        const SizedBox(height: AppSpacing.sm),
        AppButton(
          label: 'Batal',
          variant: AppButtonVariant.outline,
          onPressed: _isSubmitting ? null : _handleBack,
        ),
      ],
    );
  }
}
