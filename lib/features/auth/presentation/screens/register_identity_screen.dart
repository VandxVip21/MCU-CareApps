import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../../core/constants/app_radius.dart';
import '../../../../core/constants/app_spacing.dart';
import '../../../../core/router/app_routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../clinic/providers/facility_provider.dart';
import '../../models/auth_exceptions.dart';
import '../../models/patient_profile.dart';
import '../../providers/auth_provider.dart';
import '../../utils/pin_validator.dart';
import '../widgets/auth_header_parts.dart';

/// Layar Daftar (`/register`) mengikuti Frame 2 referensi Figma:
/// - Panah kembali kiri atas + label nama klinik aktif (tanpa logo)
/// - Judul "Buat Akun" & subjudul rata kiri
/// - Kolom: NIK, Nama Lengkap, Tanggal Lahir (`dd/MM/yyyy`), Jenis Kelamin,
///   Nomor WhatsApp (`+62` tanpa bendera), Buat PIN, Konfirmasi PIN
/// - Checkbox S&K dengan tautan `/terms` dan `/privacy`
/// - Tombol "Daftar" -> `requestOtp(register)` -> `/otp`
class RegisterIdentityScreen extends StatefulWidget {
  const RegisterIdentityScreen({super.key});

  @override
  State<RegisterIdentityScreen> createState() => _RegisterIdentityScreenState();
}

class _RegisterIdentityScreenState extends State<RegisterIdentityScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nikController = TextEditingController();
  final _nameController = TextEditingController();
  final _birthDateController = TextEditingController();
  final _phoneController = TextEditingController();
  final _pinController = TextEditingController();
  final _confirmPinController = TextEditingController();

  late final TapGestureRecognizer _termsRecognizer;
  late final TapGestureRecognizer _privacyRecognizer;

  DateTime? _birthDate;
  Gender? _selectedGender;
  bool _agreedToTerms = false;
  bool _obscurePin = true;
  bool _obscureConfirmPin = true;

  bool _showGenderError = false;
  bool _showTermsError = false;
  String? _nikServerError;
  String? _phoneServerError;

  static final DateFormat _dobFormat = DateFormat('dd/MM/yyyy');

  @override
  void initState() {
    super.initState();
    _termsRecognizer = TapGestureRecognizer()
      ..onTap = () => context.push(AppRoutes.terms);
    _privacyRecognizer = TapGestureRecognizer()
      ..onTap = () => context.push(AppRoutes.privacy);
  }

  @override
  void dispose() {
    _termsRecognizer.dispose();
    _privacyRecognizer.dispose();
    _nikController.dispose();
    _nameController.dispose();
    _birthDateController.dispose();
    _phoneController.dispose();
    _pinController.dispose();
    _confirmPinController.dispose();
    super.dispose();
  }

  Future<void> _pickBirthDate() async {
    FocusScope.of(context).unfocus();
    final primary = Theme.of(context).colorScheme.primary;
    final now = DateTime.now();
    final initial = _birthDate ?? DateTime(now.year - 26, 6, 15);
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(1925, 1, 1),
      lastDate: DateTime(now.year - 1, now.month, now.day),
      locale: const Locale('id', 'ID'),
      helpText: 'Pilih Tanggal Lahir',
      cancelText: 'Batal',
      confirmText: 'Pilih',
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: Theme.of(context).colorScheme.copyWith(
                  primary: primary,
                  onPrimary: AppColors.textOnPrimary,
                  surface: AppColors.surface,
                  onSurface: AppColors.textPrimary,
                ),
          ),
          child: child!,
        );
      },
    );

    if (picked != null && mounted) {
      setState(() {
        _birthDate = picked;
        _birthDateController.text = _dobFormat.format(picked);
      });
    }
  }

  String _formatNormalizedPhone() {
    final digits = _phoneController.text.replaceAll(RegExp(r'\D'), '');
    if (digits.startsWith('0')) return digits;
    if (digits.startsWith('62')) return '0${digits.substring(2)}';
    return '0$digits';
  }

  Future<void> _handleRegister() async {
    FocusScope.of(context).unfocus();
    setState(() {
      _nikServerError = null;
      _phoneServerError = null;
    });

    final formValid = _formKey.currentState?.validate() ?? false;
    final genderValid = _selectedGender != null;
    final termsValid = _agreedToTerms;

    setState(() {
      _showGenderError = !genderValid;
      _showTermsError = !termsValid;
    });

    if (!formValid || _birthDate == null || !genderValid || !termsValid) {
      return;
    }

    final facility = context.read<FacilityProvider>().activeFacility;
    if (facility == null) {
      context.go(AppRoutes.selectClinic);
      return;
    }

    final authProvider = context.read<AuthProvider>();
    try {
      await authProvider.registerAndRequestOtp(
        facilityId: facility.id,
        name: _nameController.text.trim(),
        nik: _nikController.text.trim(),
        dob: _birthDate!,
        gender: _selectedGender!,
        phone: _formatNormalizedPhone(),
        pin: _pinController.text.trim(),
        agreedTerms: true,
        agreedPrivacy: true,
      );

      if (mounted) {
        context.push(AppRoutes.otp);
      }
    } on DuplicateAccountException catch (e) {
      if (!mounted) return;
      setState(() {
        if (e.field == DuplicateField.nik) {
          _nikServerError = e.message;
        } else {
          _phoneServerError = e.message;
        }
      });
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
                // 1. Panah kembali kiri atas (area sentuh 48px)
                AuthBackButton(
                  onPressed:
                      isLoading ? null : () => context.go(AppRoutes.login),
                ),

                if (facility != null) ...[
                  AuthClinicLabel(displayName: facility.displayName),
                  const SizedBox(height: AppSpacing.xxs),
                ],

                // 2. Judul "Buat Akun" & Subjudul rata kiri
                Text(
                  'Buat Akun',
                  style: AppTypography.display(),
                ),
                const SizedBox(height: AppSpacing.labelGap),
                Text(
                  'Lengkapi identitas sesuai KTP untuk pendaftaran MCU',
                  style: AppTypography.body(color: AppColors.textSecondary),
                ),
                const SizedBox(height: AppSpacing.sectionGap),

                // 3a. NIK (16 digit angka)
                AppTextField(
                  label: 'NIK',
                  controller: _nikController,
                  hintText: 'Masukkan 16 digit NIK',
                  errorText: _nikServerError,
                  keyboardType: TextInputType.number,
                  textInputAction: TextInputAction.next,
                  enableSuggestions: false,
                  autocorrect: false,
                  inputFormatters: [
                    FilteringTextInputFormatter.digitsOnly,
                    LengthLimitingTextInputFormatter(16),
                  ],
                  onChanged: (_) {
                    if (_nikServerError != null) {
                      setState(() => _nikServerError = null);
                    }
                  },
                  validator: (value) {
                    final clean = (value ?? '').trim();
                    if (clean.isEmpty) return 'NIK wajib diisi';
                    if (clean.length != 16) {
                      return 'NIK harus tepat 16 digit angka';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: AppSpacing.fieldGap),

                // 3b. Nama Lengkap
                AppTextField(
                  label: 'Nama Lengkap',
                  controller: _nameController,
                  hintText: 'Sesuai KTP',
                  textCapitalization: TextCapitalization.words,
                  textInputAction: TextInputAction.next,
                  validator: (value) {
                    final trimmed = (value ?? '').trim();
                    if (trimmed.isEmpty) return 'Nama lengkap wajib diisi';
                    if (trimmed.length < 3) {
                      return 'Nama lengkap minimal 3 karakter';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: AppSpacing.fieldGap),

                // 3c. Tanggal Lahir (read-only + ikon kalender + DatePicker dd/MM/yyyy)
                AppTextField(
                  label: 'Tanggal Lahir',
                  controller: _birthDateController,
                  hintText: 'dd/MM/yyyy',
                  readOnly: true,
                  onTap: _pickBirthDate,
                  validator: (value) {
                    if (_birthDate == null || (value ?? '').isEmpty) {
                      return 'Tanggal lahir wajib diisi';
                    }
                    return null;
                  },
                  suffixIcon: const Padding(
                    padding: EdgeInsets.only(right: AppSpacing.sm),
                    child: Icon(
                      LucideIcons.calendar,
                      size: AppSpacing.md,
                      color: AppColors.textHint,
                    ),
                  ),
                  suffixIconConstraints: const BoxConstraints(
                    minWidth: AppSpacing.minTapTarget,
                    minHeight: AppSpacing.inputHeight,
                  ),
                ),
                const SizedBox(height: AppSpacing.fieldGap),

                // 3d. Jenis Kelamin (2 pilihan sejajar, tinggi & radius sama dengan kolom)
                Padding(
                  padding: const EdgeInsets.only(bottom: AppSpacing.labelGap),
                  child: Text('Jenis Kelamin', style: AppTypography.label()),
                ),
                Row(
                  children: [
                    Expanded(
                      child: _GenderChoiceBox(
                        label: Gender.M.label,
                        isSelected: _selectedGender == Gender.M,
                        hasError: _showGenderError,
                        onTap: () => setState(() {
                          _selectedGender = Gender.M;
                          _showGenderError = false;
                        }),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: _GenderChoiceBox(
                        label: Gender.F.label,
                        isSelected: _selectedGender == Gender.F,
                        hasError: _showGenderError,
                        onTap: () => setState(() {
                          _selectedGender = Gender.F;
                          _showGenderError = false;
                        }),
                      ),
                    ),
                  ],
                ),
                if (_showGenderError) ...[
                  const SizedBox(height: AppSpacing.labelGap),
                  Text(
                    'Jenis kelamin wajib dipilih',
                    style: AppTypography.caption(color: AppColors.error),
                  ),
                ],
                const SizedBox(height: AppSpacing.fieldGap),

                // 3e. Nomor WhatsApp (prefix +62 bergaya dropdown tanpa bendera)
                AppTextField(
                  label: 'Nomor WhatsApp',
                  controller: _phoneController,
                  hintText: '812 3456 7890',
                  errorText: _phoneServerError,
                  keyboardType: TextInputType.phone,
                  textInputAction: TextInputAction.next,
                  enableSuggestions: false,
                  autocorrect: false,
                  inputFormatters: [
                    FilteringTextInputFormatter.digitsOnly,
                    LengthLimitingTextInputFormatter(13),
                  ],
                  onChanged: (_) {
                    if (_phoneServerError != null) {
                      setState(() => _phoneServerError = null);
                    }
                  },
                  validator: (value) {
                    final digits = (value ?? '').replaceAll(RegExp(r'\D'), '');
                    if (digits.isEmpty) return 'Nomor WhatsApp wajib diisi';
                    final local =
                        digits.startsWith('0') ? digits.substring(1) : digits;
                    if (!local.startsWith('8') ||
                        local.length < 9 ||
                        local.length > 13) {
                      return 'Masukkan nomor WhatsApp yang valid';
                    }
                    return null;
                  },
                  prefixIcon: Container(
                    height: AppSpacing.inputHeight,
                    padding: const EdgeInsets.only(
                      left: AppSpacing.sm,
                      right: AppSpacing.xs,
                    ),
                    margin: const EdgeInsets.only(right: AppSpacing.sm),
                    decoration: const BoxDecoration(
                      border: Border(
                        right: BorderSide(color: AppColors.border, width: 1),
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          '+62',
                          style: AppTypography.body(
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        const SizedBox(width: AppSpacing.xxs),
                        const Icon(
                          LucideIcons.chevronDown,
                          size: AppSpacing.md,
                          color: AppColors.textSecondary,
                        ),
                      ],
                    ),
                  ),
                  prefixIconConstraints: const BoxConstraints(
                    minWidth: 0,
                    minHeight: AppSpacing.inputHeight,
                  ),
                ),
                const SizedBox(height: AppSpacing.fieldGap),

                // 3f. Buat PIN (6 digit, angka, disembunyikan, ikon mata)
                AppTextField(
                  label: 'Buat PIN',
                  controller: _pinController,
                  hintText: 'Masukkan 6 digit PIN',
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
                      size: AppSpacing.iconMd,
                      color: AppColors.textHint,
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.fieldGap),

                // 3g. Konfirmasi PIN
                AppTextField(
                  label: 'Konfirmasi PIN',
                  controller: _confirmPinController,
                  hintText: 'Ulangi 6 digit PIN',
                  keyboardType: TextInputType.number,
                  textInputAction: TextInputAction.done,
                  obscureText: _obscureConfirmPin,
                  enableSuggestions: false,
                  autocorrect: false,
                  inputFormatters: [
                    FilteringTextInputFormatter.digitsOnly,
                    LengthLimitingTextInputFormatter(6),
                  ],
                  validator: (value) =>
                      PinValidator.validateConfirmPin(value, _pinController.text),
                  onFieldSubmitted: (_) => _handleRegister(),
                  suffixIcon: IconButton(
                    tooltip: _obscureConfirmPin
                        ? 'Tampilkan konfirmasi PIN'
                        : 'Sembunyikan konfirmasi PIN',
                    onPressed: () => setState(
                      () => _obscureConfirmPin = !_obscureConfirmPin,
                    ),
                    icon: Icon(
                      _obscureConfirmPin ? LucideIcons.eyeOff : LucideIcons.eye,
                      size: AppSpacing.iconMd,
                      color: AppColors.textHint,
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.fieldGap),

                // 4. Checkbox Syarat & Ketentuan + tautan /terms & /privacy
                Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    SizedBox(
                      width: AppSpacing.minTapTarget,
                      height: AppSpacing.minTapTarget,
                      child: Checkbox(
                        value: _agreedToTerms,
                        onChanged: (checked) => setState(() {
                          _agreedToTerms = checked ?? false;
                          if (_agreedToTerms) _showTermsError = false;
                        }),
                        activeColor: primary,
                        checkColor: AppColors.textOnPrimary,
                        side: BorderSide(
                          color: _showTermsError
                              ? AppColors.error
                              : AppColors.border,
                          width: 1.4,
                        ),
                        shape: const RoundedRectangleBorder(
                          borderRadius: AppRadius.smAll,
                        ),
                      ),
                    ),
                    Expanded(
                      child: Text.rich(
                        TextSpan(
                          style: AppTypography.caption(
                            color: AppColors.textSecondary,
                          ),
                          children: [
                            const TextSpan(text: 'Saya menyetujui '),
                            TextSpan(
                              text: 'Syarat & Ketentuan',
                              recognizer: _termsRecognizer,
                              style: AppTypography.caption(
                                color: primary,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const TextSpan(text: ' serta '),
                            TextSpan(
                              text: 'Kebijakan Privasi',
                              recognizer: _privacyRecognizer,
                              style: AppTypography.caption(
                                color: primary,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
                if (_showTermsError) ...[
                  Padding(
                    padding: const EdgeInsets.only(left: AppSpacing.minTapTarget),
                    child: Text(
                      'Anda wajib menyetujui Syarat & Ketentuan serta Kebijakan Privasi',
                      style: AppTypography.caption(color: AppColors.error),
                    ),
                  ),
                ],
                const SizedBox(height: AppSpacing.sectionGap),

                // 5. Tombol "Daftar" -> requestOtp(register) -> /otp
                AppButton(
                  label: 'Daftar',
                  isLoading: isLoading,
                  onPressed: _handleRegister,
                ),
                const SizedBox(height: AppSpacing.sectionGap),

                // 6. Teks bawah "Sudah punya akun? Masuk"
                Center(
                  child: Wrap(
                    alignment: WrapAlignment.center,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Text(
                        'Sudah punya akun?',
                        style: AppTypography.body(
                          color: AppColors.textSecondary,
                        ),
                      ),
                      TextButton(
                        onPressed: isLoading
                            ? null
                            : () => context.go(AppRoutes.login),
                        style: TextButton.styleFrom(
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppSpacing.xs,
                          ),
                        ),
                        child: Text(
                          'Masuk',
                          style: AppTypography.body(
                            color: primary,
                            fontWeight: FontWeight.w600,
                          ),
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

class _GenderChoiceBox extends StatelessWidget {
  const _GenderChoiceBox({
    required this.label,
    required this.isSelected,
    required this.hasError,
    required this.onTap,
  });

  final String label;
  final bool isSelected;
  final bool hasError;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final primary = Theme.of(context).colorScheme.primary;
    final softBg = AppColors.softFromPrimary(primary);

    return Semantics(
      button: true,
      selected: isSelected,
      label: 'Jenis kelamin $label',
      child: Material(
        color: isSelected ? softBg : AppColors.surface,
        borderRadius: AppRadius.mdAll,
        child: InkWell(
          borderRadius: AppRadius.mdAll,
          onTap: onTap,
          child: Container(
            height: AppSpacing.inputHeight,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              borderRadius: AppRadius.mdAll,
              border: Border.all(
                color: hasError
                    ? AppColors.error
                    : isSelected
                        ? primary
                        : AppColors.border,
                width: isSelected ? 1.4 : 1,
              ),
            ),
            child: Text(
              label,
              style: AppTypography.body(
                fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
                color: isSelected ? primary : AppColors.textPrimary,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
