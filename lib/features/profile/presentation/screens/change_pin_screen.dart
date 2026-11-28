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
import '../../../auth/utils/pin_validator.dart';

/// Layar Ubah PIN (`/profile/change-pin`, di luar shell navigasi bawah).
///
/// Memverifikasi PIN saat ini (kesalahan dihitung ke kunci akun 5x),
/// memvalidasi kekuatan PIN baru melalui [PinValidator], menolak PIN yang sama
/// dengan PIN lama, dan menampilkan pesan galat yang jelas.
class ChangePinScreen extends StatefulWidget {
  const ChangePinScreen({super.key});

  @override
  State<ChangePinScreen> createState() => _ChangePinScreenState();
}

class _ChangePinScreenState extends State<ChangePinScreen> {
  final _formKey = GlobalKey<FormState>();
  final _currentPinController = TextEditingController();
  final _newPinController = TextEditingController();
  final _confirmPinController = TextEditingController();

  bool _obscureCurrent = true;
  bool _obscureNew = true;
  bool _obscureConfirm = true;
  bool _isSubmitting = false;
  String? _errorMessage;

  @override
  void dispose() {
    _currentPinController.dispose();
    _newPinController.dispose();
    _confirmPinController.dispose();
    super.dispose();
  }

  void _handleBack() {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(AppRoutes.profile);
    }
  }

  Future<void> _handleSubmit() async {
    FocusScope.of(context).unfocus();
    setState(() => _errorMessage = null);

    if (!(_formKey.currentState?.validate() ?? false)) return;

    setState(() => _isSubmitting = true);
    try {
      await context.read<AuthProvider>().changePin(
            currentPin: _currentPinController.text.trim(),
            newPin: _newPinController.text.trim(),
          );
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(content: Text('PIN berhasil diubah')),
        );
      _handleBack();
    } on WrongPinException catch (e) {
      if (!mounted) return;
      setState(() => _errorMessage = e.message);
    } on SamePinException catch (e) {
      if (!mounted) return;
      setState(() => _errorMessage = e.message);
    } on WeakPinException catch (e) {
      if (!mounted) return;
      setState(() => _errorMessage = e.message);
    } on AccountLockedException catch (e) {
      if (!mounted) return;
      final now = context.read<AppClock>()();
      setState(() => _errorMessage = e.message(now));
    } catch (_) {
      if (!mounted) return;
      setState(
        () => _errorMessage = 'Gagal menyimpan PIN baru. Silakan coba lagi.',
      );
    } finally {
      if (mounted) {
        setState(() => _isSubmitting = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final pinFormatters = <TextInputFormatter>[
      FilteringTextInputFormatter.digitsOnly,
      LengthLimitingTextInputFormatter(6),
    ];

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
          child: Form(
            key: _formKey,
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
                    Text('Ubah PIN', style: AppTypography.title()),
                  ],
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  'Gunakan kombinasi 6 digit angka yang tidak berurutan dan tidak sama semua.',
                  style: AppTypography.body(color: AppColors.textSecondary),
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
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Icon(
                            LucideIcons.circleAlert,
                            size: AppSpacing.iconMd,
                            color: AppColors.error,
                          ),
                          const SizedBox(width: AppSpacing.sm),
                          Expanded(
                            child: Text(
                              _errorMessage!,
                              style: AppTypography.body(
                                color: AppColors.error,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                ],
                AppTextField(
                  label: 'PIN Saat Ini',
                  controller: _currentPinController,
                  hintText: 'Masukkan 6 digit PIN saat ini',
                  keyboardType: TextInputType.number,
                  textInputAction: TextInputAction.next,
                  inputFormatters: pinFormatters,
                  obscureText: _obscureCurrent,
                  enableSuggestions: false,
                  autocorrect: false,
                  validator: PinValidator.validateLoginPin,
                  suffixIcon: IconButton(
                    tooltip:
                        _obscureCurrent ? 'Tampilkan PIN saat ini' : 'Sembunyikan PIN saat ini',
                    onPressed: () =>
                        setState(() => _obscureCurrent = !_obscureCurrent),
                    icon: Icon(
                      _obscureCurrent ? LucideIcons.eye : LucideIcons.eyeOff,
                      size: AppSpacing.iconMd,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                AppTextField(
                  label: 'PIN Baru',
                  controller: _newPinController,
                  hintText: 'Masukkan 6 digit PIN baru',
                  keyboardType: TextInputType.number,
                  textInputAction: TextInputAction.next,
                  inputFormatters: pinFormatters,
                  obscureText: _obscureNew,
                  enableSuggestions: false,
                  autocorrect: false,
                  validator: (value) {
                    final weak = PinValidator.validateNewPin(value);
                    if (weak != null) return weak;
                    if (value != null &&
                        value.trim() == _currentPinController.text.trim()) {
                      return 'PIN baru tidak boleh sama dengan PIN saat ini.';
                    }
                    return null;
                  },
                  suffixIcon: IconButton(
                    tooltip: _obscureNew ? 'Tampilkan PIN baru' : 'Sembunyikan PIN baru',
                    onPressed: () => setState(() => _obscureNew = !_obscureNew),
                    icon: Icon(
                      _obscureNew ? LucideIcons.eye : LucideIcons.eyeOff,
                      size: AppSpacing.iconMd,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                AppTextField(
                  label: 'Konfirmasi PIN Baru',
                  controller: _confirmPinController,
                  hintText: 'Ulangi 6 digit PIN baru',
                  keyboardType: TextInputType.number,
                  textInputAction: TextInputAction.done,
                  inputFormatters: pinFormatters,
                  obscureText: _obscureConfirm,
                  enableSuggestions: false,
                  autocorrect: false,
                  validator: (value) => PinValidator.validateConfirmPin(
                    value,
                    _newPinController.text,
                  ),
                  onFieldSubmitted: (_) => _handleSubmit(),
                  suffixIcon: IconButton(
                    tooltip: _obscureConfirm
                        ? 'Tampilkan konfirmasi PIN'
                        : 'Sembunyikan konfirmasi PIN',
                    onPressed: () =>
                        setState(() => _obscureConfirm = !_obscureConfirm),
                    icon: Icon(
                      _obscureConfirm ? LucideIcons.eye : LucideIcons.eyeOff,
                      size: AppSpacing.iconMd,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.xl),
                AppButton(
                  label: 'Simpan PIN',
                  isLoading: _isSubmitting,
                  onPressed: _handleSubmit,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
