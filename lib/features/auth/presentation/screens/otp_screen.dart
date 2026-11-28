import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../../core/constants/app_spacing.dart';
import '../../../../core/router/app_routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/otp_input.dart';
import '../../../clinic/providers/facility_provider.dart';
import '../../models/auth_exceptions.dart';
import '../../models/auth_session.dart';
import '../../providers/auth_provider.dart';
import '../widgets/auth_header_parts.dart';

/// Layar Verifikasi OTP WhatsApp (`/otp`) untuk pendaftaran baru (`register`)
/// maupun pemulihan PIN (`recovery`).
class OtpScreen extends StatefulWidget {
  const OtpScreen({super.key});

  @override
  State<OtpScreen> createState() => _OtpScreenState();
}

class _OtpScreenState extends State<OtpScreen> {
  static const int _initialCountdownSeconds = 60;

  String _code = '';
  String? _errorMessage;
  int _secondsRemaining = _initialCountdownSeconds;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _startCountdown();
  }

  void _startCountdown() {
    _timer?.cancel();
    setState(() => _secondsRemaining = _initialCountdownSeconds);
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      if (_secondsRemaining <= 1) {
        timer.cancel();
        setState(() => _secondsRemaining = 0);
      } else {
        setState(() => _secondsRemaining -= 1);
      }
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Future<void> _handleVerify() async {
    FocusScope.of(context).unfocus();
    if (_code.length != 6) {
      setState(() => _errorMessage = 'Masukkan 6 digit kode verifikasi.');
      return;
    }

    setState(() => _errorMessage = null);
    final authProvider = context.read<AuthProvider>();

    try {
      final purpose = await authProvider.verifyOtp(_code);
      if (!mounted) return;
      if (purpose == OtpPurpose.register) {
        context.go(AppRoutes.home);
      } else {
        context.go(AppRoutes.resetPin);
      }
    } on InvalidOtpException catch (e) {
      if (mounted) {
        setState(() => _errorMessage = e.message);
      }
    } catch (_) {
      if (mounted) {
        setState(() => _errorMessage = 'Verifikasi OTP gagal. Coba lagi.');
      }
    }
  }

  Future<void> _handleResend() async {
    if (_secondsRemaining > 0) return;
    setState(() => _errorMessage = null);
    await context.read<AuthProvider>().resendOtp();
    if (!mounted) return;
    _startCountdown();
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        const SnackBar(content: Text('Kode OTP baru telah dikirim.')),
      );
  }

  void _handleChangeNumber() {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(AppRoutes.login);
    }
  }

  @override
  Widget build(BuildContext context) {
    final primary = Theme.of(context).colorScheme.primary;
    final facility = context.watch<FacilityProvider>().activeFacility;
    final authProvider = context.watch<AuthProvider>();
    final isLoading = authProvider.isLoading;
    final maskedPhone = authProvider.maskedOtpPhone.isNotEmpty
        ? authProvider.maskedOtpPhone
        : '+62xxxx';

    return Scaffold(
      backgroundColor: AppColors.background,
      resizeToAvoidBottomInset: true,
      body: SafeArea(
        child: SingleChildScrollView(
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          padding: AppSpacing.authPagePadding,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              AuthBackButton(
                onPressed: isLoading ? null : _handleChangeNumber,
              ),
              if (facility != null) ...[
                AuthClinicLabel(displayName: facility.displayName),
                const SizedBox(height: AppSpacing.xxs),
              ],
              Text(
                'Verifikasi WhatsApp',
                style: AppTypography.display(),
              ),
              const SizedBox(height: AppSpacing.labelGap),
              Text(
                'Kode 6 digit dikirim ke $maskedPhone',
                style: AppTypography.body(color: AppColors.textSecondary),
              ),
              const SizedBox(height: AppSpacing.xl),

              if (_errorMessage != null) ...[
                AuthStatusBanner(message: _errorMessage!),
                const SizedBox(height: AppSpacing.fieldGap),
              ],

              OtpInput(
                enabled: !isLoading,
                hasError: _errorMessage != null,
                onChanged: (value) {
                  setState(() {
                    _code = value;
                    if (_errorMessage != null) _errorMessage = null;
                  });
                },
              ),

              if (kDebugMode) ...[
                const SizedBox(height: AppSpacing.sm),
                Text(
                  'Mode debug: gunakan kode 123456',
                  style: AppTypography.caption(color: AppColors.textSecondary),
                ),
              ],
              const SizedBox(height: AppSpacing.sectionGap),

              AppButton(
                label: 'Verifikasi',
                isLoading: isLoading,
                onPressed: _code.length == 6 ? _handleVerify : null,
              ),
              const SizedBox(height: AppSpacing.md),

              Center(
                child: _secondsRemaining > 0
                    ? Padding(
                        padding: const EdgeInsets.symmetric(
                          vertical: AppSpacing.sm,
                        ),
                        child: Text(
                          'Kirim ulang kode dalam $_secondsRemaining detik',
                          style: AppTypography.caption(
                            color: AppColors.textSecondary,
                          ),
                        ),
                      )
                    : TextButton(
                        onPressed: isLoading ? null : _handleResend,
                        child: Text(
                          'Kirim ulang kode',
                          style: AppTypography.body(
                            color: primary,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
              ),
              Center(
                child: TextButton(
                  onPressed: isLoading ? null : _handleChangeNumber,
                  child: Text(
                    'Ganti nomor',
                    style: AppTypography.caption(
                      color: primary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
