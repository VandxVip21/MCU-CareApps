import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../../core/constants/app_spacing.dart';
import '../../../../core/router/app_routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../clinic/providers/facility_provider.dart';
import '../../providers/auth_provider.dart';
import '../../utils/pin_validator.dart';
import '../widgets/auth_header_parts.dart';

/// Layar Reset PIN (`/reset-pin`): mengatur PIN 6 digit baru dengan aturan
/// validasi identik seperti saat pendaftaran.
class ResetPinScreen extends StatefulWidget {
  const ResetPinScreen({super.key});

  @override
  State<ResetPinScreen> createState() => _ResetPinScreenState();
}

class _ResetPinScreenState extends State<ResetPinScreen> {
  final _formKey = GlobalKey<FormState>();
  final _pinController = TextEditingController();
  final _confirmPinController = TextEditingController();

  bool _obscurePin = true;
  bool _obscureConfirm = true;
  String? _errorMessage;

  @override
  void dispose() {
    _pinController.dispose();
    _confirmPinController.dispose();
    super.dispose();
  }

  Future<void> _handleSavePin() async {
    FocusScope.of(context).unfocus();
    setState(() => _errorMessage = null);

    if (!(_formKey.currentState?.validate() ?? false)) return;

    final authProvider = context.read<AuthProvider>();
    try {
      await authProvider.resetPin(_pinController.text.trim());
      if (!mounted) return;
      context.go(
        AppRoutes.login,
        extra: 'PIN berhasil diperbarui. Silakan masuk dengan PIN baru Anda.',
      );
    } catch (e) {
      if (mounted) {
        setState(() => _errorMessage = e.toString());
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final facility = context.watch<FacilityProvider>().activeFacility;
    final isLoading = context.select<AuthProvider, bool>((p) => p.isLoading);

    return Scaffold(
      backgroundColor: AppColors.background,
      resizeToAvoidBottomInset: true,
      body: SafeArea(
        child: SingleChildScrollView(
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          padding: AppSpacing.authPagePadding,
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                AuthBackButton(
                  onPressed:
                      isLoading ? null : () => context.go(AppRoutes.login),
                ),
                if (facility != null) ...[
                  AuthClinicLabel(displayName: facility.displayName),
                  const SizedBox(height: AppSpacing.xxs),
                ],
                Text(
                  'Reset PIN',
                  style: AppTypography.display(),
                ),
                const SizedBox(height: AppSpacing.labelGap),
                Text(
                  'Buat PIN 6 digit baru untuk mengamankan akun Anda.',
                  style: AppTypography.body(color: AppColors.textSecondary),
                ),
                const SizedBox(height: AppSpacing.xl),

                if (_errorMessage != null) ...[
                  AuthStatusBanner(message: _errorMessage!),
                  const SizedBox(height: AppSpacing.fieldGap),
                ],

                AppTextField(
                  label: 'PIN Baru',
                  controller: _pinController,
                  hintText: 'Masukkan 6 digit PIN baru',
                  keyboardType: TextInputType.number,
                  textInputAction: TextInputAction.next,
                  obscureText: _obscurePin,
                  enableSuggestions: false,
                  autocorrect: false,
                  inputFormatters: [
                    FilteringTextInputFormatter.digitsOnly,
                    LengthLimitingTextInputFormatter(6),
                  ],
                  validator: PinValidator.validateNewPin,
                  suffixIcon: IconButton(
                    tooltip: _obscurePin ? 'Tampilkan PIN' : 'Sembunyikan PIN',
                    onPressed: () => setState(() => _obscurePin = !_obscurePin),
                    icon: Icon(
                      _obscurePin ? LucideIcons.eyeOff : LucideIcons.eye,
                      size: AppSpacing.lg,
                      color: AppColors.textHint,
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.fieldGap),

                AppTextField(
                  label: 'Konfirmasi PIN Baru',
                  controller: _confirmPinController,
                  hintText: 'Ulangi 6 digit PIN baru',
                  keyboardType: TextInputType.number,
                  textInputAction: TextInputAction.done,
                  obscureText: _obscureConfirm,
                  enableSuggestions: false,
                  autocorrect: false,
                  inputFormatters: [
                    FilteringTextInputFormatter.digitsOnly,
                    LengthLimitingTextInputFormatter(6),
                  ],
                  validator: (value) =>
                      PinValidator.validateConfirmPin(value, _pinController.text),
                  onFieldSubmitted: (_) => _handleSavePin(),
                  suffixIcon: IconButton(
                    tooltip: _obscureConfirm
                        ? 'Tampilkan konfirmasi PIN'
                        : 'Sembunyikan konfirmasi PIN',
                    onPressed: () =>
                        setState(() => _obscureConfirm = !_obscureConfirm),
                    icon: Icon(
                      _obscureConfirm ? LucideIcons.eyeOff : LucideIcons.eye,
                      size: AppSpacing.lg,
                      color: AppColors.textHint,
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.sectionGap),

                AppButton(
                  label: 'Simpan PIN',
                  isLoading: isLoading,
                  onPressed: _handleSavePin,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
