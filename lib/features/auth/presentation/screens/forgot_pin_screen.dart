import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../../core/constants/app_spacing.dart';
import '../../../../core/router/app_routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../clinic/providers/facility_provider.dart';
import '../../models/auth_exceptions.dart';
import '../../providers/auth_provider.dart';
import '../widgets/auth_header_parts.dart';

/// Layar Lupa PIN (`/forgot-pin`): mengirim OTP pemulihan ke WhatsApp terdaftar.
class ForgotPinScreen extends StatefulWidget {
  const ForgotPinScreen({super.key});

  @override
  State<ForgotPinScreen> createState() => _ForgotPinScreenState();
}

class _ForgotPinScreenState extends State<ForgotPinScreen> {
  final _formKey = GlobalKey<FormState>();
  final _identifierController = TextEditingController();
  String? _fieldError;

  @override
  void dispose() {
    _identifierController.dispose();
    super.dispose();
  }

  Future<void> _handleSendCode() async {
    FocusScope.of(context).unfocus();
    setState(() => _fieldError = null);

    if (!(_formKey.currentState?.validate() ?? false)) return;

    final facility = context.read<FacilityProvider>().activeFacility;
    if (facility == null) {
      context.go(AppRoutes.selectClinic);
      return;
    }

    final authProvider = context.read<AuthProvider>();
    try {
      await authProvider.requestRecoveryOtp(
        facilityId: facility.id,
        identifier: _identifierController.text,
      );
      if (mounted) {
        context.push(AppRoutes.otp);
      }
    } on AccountNotFoundException catch (e) {
      if (mounted) {
        setState(() => _fieldError = e.message);
      }
    } catch (_) {
      if (mounted) {
        setState(
          () => _fieldError = 'Gagal mengirim kode verifikasi. Coba lagi.',
        );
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
                  'Lupa PIN',
                  style: AppTypography.display(),
                ),
                const SizedBox(height: AppSpacing.labelGap),
                Text(
                  'Masukkan NIK atau Nomor WhatsApp terdaftar untuk menerima kode verifikasi.',
                  style: AppTypography.body(color: AppColors.textSecondary),
                ),
                const SizedBox(height: AppSpacing.xl),
                AppTextField(
                  label: 'NIK / Nomor WhatsApp',
                  controller: _identifierController,
                  hintText: 'Masukkan 16 digit NIK atau 08xxxx',
                  errorText: _fieldError,
                  keyboardType: TextInputType.number,
                  textInputAction: TextInputAction.done,
                  enableSuggestions: false,
                  autocorrect: false,
                  inputFormatters: [
                    FilteringTextInputFormatter.digitsOnly,
                    LengthLimitingTextInputFormatter(16),
                  ],
                  onChanged: (_) {
                    if (_fieldError != null) {
                      setState(() => _fieldError = null);
                    }
                  },
                  onFieldSubmitted: (_) => _handleSendCode(),
                  validator: (value) {
                    final digits = (value ?? '').replaceAll(RegExp(r'\D'), '');
                    if (digits.isEmpty) {
                      return 'NIK atau Nomor WhatsApp wajib diisi';
                    }
                    if (digits.length < 10 || digits.length > 16) {
                      return 'Masukkan NIK (16 digit) atau Nomor WhatsApp aktif';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: AppSpacing.sectionGap),
                AppButton(
                  label: 'Kirim Kode',
                  isLoading: isLoading,
                  onPressed: _handleSendCode,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
