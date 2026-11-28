import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../../core/config/app_config.dart';
import '../../../../core/constants/app_spacing.dart';
import '../../../../core/router/app_router.dart';
import '../../../../core/router/app_routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../../core/widgets/auth_segment_tabs.dart';
import '../../../../core/widgets/demo_mode_badge.dart';
import '../../../clinic/providers/facility_provider.dart';
import '../../../pwa/widgets/ios_install_prompt_sheet.dart';
import '../../models/auth_exceptions.dart';
import '../../providers/auth_provider.dart';
import '../../utils/pin_validator.dart';
import '../widgets/auth_header_parts.dart';

/// Layar Masuk (`/login`) mengikuti Frame 1 referensi Figma:
/// - Label kecil nama klinik aktif di atas (tanpa logo)
/// - `AuthSegmentTabs` ("Masuk | Daftar") tanpa animasi geser
/// - Judul "Masuk", subjudul singkat
/// - Kolom "NIK / Nomor WhatsApp" & "PIN" (6 digit, disembunyikan, ikon mata)
/// - Tautan "Lupa PIN?" di kanan, tombol "Masuk", tautan Daftar & Ganti klinik
/// - Kaki: nama klinik & kontak CS berkontras cukup
class LoginScreen extends StatefulWidget {
  const LoginScreen({
    super.key,
    this.successMessage,
    this.demoMode = AppConfig.isDemoMode,
  });

  final String? successMessage;
  final bool demoMode;

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _identifierController = TextEditingController();
  final _pinController = TextEditingController();

  bool _obscurePin = true;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final notice = widget.successMessage ??
          context.read<AuthProvider>().consumePendingLoginMessage();
      if (notice != null && notice.isNotEmpty) {
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            SnackBar(content: Text(notice)),
          );
      }
      IosInstallPromptSheet.maybeShow(context);
    });
  }

  @override
  void dispose() {
    _identifierController.dispose();
    _pinController.dispose();
    super.dispose();
  }

  String? _validateIdentifier(String? value) {
    final digits = (value ?? '').replaceAll(RegExp(r'\D'), '');
    if (digits.isEmpty) {
      return 'NIK atau Nomor WhatsApp wajib diisi';
    }
    if (digits.length < 10 || digits.length > 16) {
      return 'Masukkan NIK (16 digit) atau Nomor WhatsApp aktif';
    }
    return null;
  }

  Future<void> _handleLogin() async {
    FocusScope.of(context).unfocus();
    setState(() => _errorMessage = null);

    if (!(_formKey.currentState?.validate() ?? false)) return;

    final facility = context.read<FacilityProvider>().activeFacility;
    if (facility == null) {
      context.go(AppRoutes.selectClinic);
      return;
    }

    final authProvider = context.read<AuthProvider>();
    try {
      await authProvider.login(
        facilityId: facility.id,
        identifier: _identifierController.text,
        pin: _pinController.text,
      );
      if (mounted) {
        final redirectTarget = AppRouter.sanitizeRedirectTarget(
          GoRouterState.of(context).uri.queryParameters['redirect'],
        );
        context.go(redirectTarget ?? AppRoutes.home);
      }
    } on AccountLockedException catch (e) {
      if (mounted) {
        setState(() => _errorMessage = e.message());
      }
    } on InvalidCredentialsException catch (e) {
      if (mounted) {
        setState(() => _errorMessage = e.message);
      }
    } catch (_) {
      if (mounted) {
        setState(() => _errorMessage = 'NIK/WhatsApp atau PIN salah');
      }
    }
  }

  Future<void> _handleChangeClinic() async {
    await context.read<FacilityProvider>().clear();
    if (mounted) {
      context.go(AppRoutes.selectClinic);
    }
  }

  @override
  Widget build(BuildContext context) {
    final primary = Theme.of(context).colorScheme.primary;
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
                const SizedBox(height: AppSpacing.xs),
                if (facility != null || widget.demoMode) ...[
                  Row(
                    children: [
                      if (facility != null)
                        Expanded(
                          child: AuthClinicLabel(
                            displayName: facility.displayName,
                          ),
                        )
                      else
                        const Spacer(),
                      if (widget.demoMode) const DemoModeBadge(),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.sm),
                ],

                // Segmented Tabs "Masuk | Daftar" sesuai Frame 1
                AuthSegmentTabs(
                  activeIndex: 0,
                  onChanged: (index) {
                    if (index == 1 && !isLoading) {
                      context.go(AppRoutes.register);
                    }
                  },
                ),
                const SizedBox(height: AppSpacing.xl),

                // Judul "Masuk" & subjudul singkat rata kiri
                Text(
                  'Masuk',
                  style: AppTypography.display(),
                ),
                const SizedBox(height: AppSpacing.labelGap),
                Text(
                  'Masuk untuk mengakses jadwal & hasil MCU.',
                  style: AppTypography.body(color: AppColors.textSecondary),
                ),
                const SizedBox(height: AppSpacing.sectionGap),

                if (_errorMessage != null) ...[
                  AuthStatusBanner(message: _errorMessage!),
                  const SizedBox(height: AppSpacing.fieldGap),
                ],

                // Kolom NIK / Nomor WhatsApp
                AppTextField(
                  label: 'NIK / Nomor WhatsApp',
                  controller: _identifierController,
                  hintText: 'Masukkan 16 digit NIK atau 08xxxx',
                  keyboardType: TextInputType.number,
                  textInputAction: TextInputAction.next,
                  enableSuggestions: false,
                  autocorrect: false,
                  inputFormatters: [
                    FilteringTextInputFormatter.digitsOnly,
                    LengthLimitingTextInputFormatter(16),
                  ],
                  validator: _validateIdentifier,
                  onChanged: (_) {
                    if (_errorMessage != null) {
                      setState(() => _errorMessage = null);
                    }
                  },
                ),
                const SizedBox(height: AppSpacing.fieldGap),

                // Kolom PIN (6 digit, angka, disembunyikan, ikon mata)
                AppTextField(
                  label: 'PIN',
                  controller: _pinController,
                  hintText: 'Masukkan 6 digit PIN',
                  keyboardType: TextInputType.number,
                  textInputAction: TextInputAction.done,
                  obscureText: _obscurePin,
                  enableSuggestions: false,
                  autocorrect: false,
                  inputFormatters: [
                    FilteringTextInputFormatter.digitsOnly,
                    LengthLimitingTextInputFormatter(6),
                  ],
                  validator: PinValidator.validateLoginPin,
                  onFieldSubmitted: (_) => _handleLogin(),
                  onChanged: (_) {
                    if (_errorMessage != null) {
                      setState(() => _errorMessage = null);
                    }
                  },
                  suffixIcon: IconButton(
                    tooltip: _obscurePin ? 'Tampilkan PIN' : 'Sembunyikan PIN',
                    onPressed: () => setState(() => _obscurePin = !_obscurePin),
                    icon: Icon(
                      _obscurePin ? LucideIcons.eyeOff : LucideIcons.eye,
                      size: AppSpacing.iconMd,
                      color: AppColors.textHint,
                    ),
                  ),
                ),

                // Tautan "Lupa PIN?" di kanan
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton(
                    onPressed: isLoading
                        ? null
                        : () => context.push(AppRoutes.forgotPin),
                    style: TextButton.styleFrom(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.xxs,
                      ),
                    ),
                    child: Text(
                      'Lupa PIN?',
                      style: AppTypography.label(
                        color: primary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.xxs),

                if (kDebugMode && AppConfig.showDemoAccount) ...[
                  Padding(
                    padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                    child: Text(
                      'Debug: 3279011508920004 / PIN 246810',
                      style: AppTypography.caption(),
                    ),
                  ),
                ],

                // Tombol utama "Masuk"
                AppButton(
                  label: 'Masuk',
                  isLoading: isLoading,
                  onPressed: _handleLogin,
                ),
                const SizedBox(height: AppSpacing.sectionGap),

                // Teks bawah: "Belum terdaftar? Daftar di sini"
                Center(
                  child: Wrap(
                    alignment: WrapAlignment.center,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Text(
                        'Belum terdaftar?',
                        style: AppTypography.body(
                          color: AppColors.textSecondary,
                        ),
                      ),
                      TextButton(
                        onPressed: isLoading
                            ? null
                            : () => context.go(AppRoutes.register),
                        style: TextButton.styleFrom(
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppSpacing.xs,
                          ),
                        ),
                        child: Text(
                          'Daftar di sini',
                          style: AppTypography.body(
                            color: primary,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                // Tautan kecil "Ganti klinik"
                Center(
                  child: TextButton(
                    onPressed: isLoading ? null : _handleChangeClinic,
                    child: Text(
                      'Ganti klinik',
                      style: AppTypography.caption(
                        color: primary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.md),

                // Kaki: nama klinik & kontak CS (kontras cukup >= AA)
                if (facility != null)
                  Center(
                    child: Column(
                      children: [
                        Text(
                          facility.name,
                          textAlign: TextAlign.center,
                          style: AppTypography.caption(
                            color: AppColors.textSecondary,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: AppSpacing.xxs),
                        Text(
                          'Layanan CS: ${facility.phone}',
                          textAlign: TextAlign.center,
                          style: AppTypography.caption(
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
