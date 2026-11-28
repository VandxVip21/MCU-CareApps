import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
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
import '../../../pwa/widgets/ios_install_prompt_sheet.dart';
import '../../providers/facility_provider.dart';

/// Layar Pilih Klinik (`/select-clinic`), tampil bila belum ada klinik aktif.
class SelectClinicScreen extends StatefulWidget {
  const SelectClinicScreen({super.key});

  @override
  State<SelectClinicScreen> createState() => _SelectClinicScreenState();
}

class _SelectClinicScreenState extends State<SelectClinicScreen> {
  final _formKey = GlobalKey<FormState>();
  final _codeController = TextEditingController();
  String? _fieldError;

  @override
  void initState() {
    super.initState();
    _fieldError = context.read<FacilityProvider>().consumeError();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      IosInstallPromptSheet.maybeShow(context);
    });
  }

  @override
  void dispose() {
    _codeController.dispose();
    super.dispose();
  }

  Future<void> _handleContinue() async {
    FocusScope.of(context).unfocus();
    setState(() => _fieldError = null);

    if (!(_formKey.currentState?.validate() ?? false)) return;

    final facilityProvider = context.read<FacilityProvider>();
    try {
      await facilityProvider.setByCode(_codeController.text);
      if (mounted) {
        final redirectTarget = AppRouter.sanitizeRedirectTarget(
          GoRouterState.of(context).uri.queryParameters['redirect'],
        );
        if (redirectTarget != null) {
          context.go(
            Uri(
              path: AppRoutes.login,
              queryParameters: {'redirect': redirectTarget},
            ).toString(),
          );
        } else {
          context.go(AppRoutes.login);
        }
      }
    } on FacilitySelectionException catch (e) {
      if (mounted) {
        setState(() => _fieldError = e.message);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isLoading =
        context.select<FacilityProvider, bool>((p) => p.isLoading);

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
                const SizedBox(height: AppSpacing.xl),
                Text(
                  'Pilih Klinik',
                  style: AppTypography.display(),
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  'Masukkan kode klinik dari loket atau brosur klinik Anda.',
                  style: AppTypography.body(color: AppColors.textSecondary),
                ),
                const SizedBox(height: AppSpacing.xl),
                AppTextField(
                  label: 'Kode Klinik',
                  controller: _codeController,
                  hintText: 'Contoh: SENTRA01',
                  errorText: _fieldError,
                  textCapitalization: TextCapitalization.characters,
                  textInputAction: TextInputAction.done,
                  enableSuggestions: false,
                  autocorrect: false,
                  inputFormatters: [
                    FilteringTextInputFormatter.allow(RegExp(r'[A-Za-z0-9]')),
                    _UpperCaseTextFormatter(),
                    LengthLimitingTextInputFormatter(16),
                  ],
                  onChanged: (_) {
                    if (_fieldError != null) {
                      setState(() => _fieldError = null);
                    }
                  },
                  onFieldSubmitted: (_) => _handleContinue(),
                  validator: (value) {
                    if ((value ?? '').trim().isEmpty) {
                      return 'Kode klinik wajib diisi';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: AppSpacing.sectionGap),
                AppButton(
                  label: 'Lanjutkan',
                  isLoading: isLoading,
                  onPressed: _handleContinue,
                ),
                if (AppConfig.enableQrScan) ...[
                  const SizedBox(height: AppSpacing.sm),
                  AppButton(
                    label: 'Pindai QR Klinik',
                    variant: AppButtonVariant.outline,
                    onPressed: null,
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _UpperCaseTextFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    return newValue.copyWith(text: newValue.text.toUpperCase());
  }
}
