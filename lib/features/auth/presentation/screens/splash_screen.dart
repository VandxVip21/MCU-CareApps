import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../../core/constants/app_spacing.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../clinic/providers/facility_provider.dart';
import '../../providers/auth_provider.dart';

/// Layar bootstrap awal yang memuat klinik tersimpan dan sesi pasien lokal,
/// lalu menyerahkan pengalihan rute sepenuhnya kepada redirect `GoRouter`.
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        _bootstrap();
      }
    });
  }

  Future<void> _bootstrap() async {
    final facilityProvider = context.read<FacilityProvider>();
    final authProvider = context.read<AuthProvider>();
    await Future.wait([
      facilityProvider.loadSaved(),
      authProvider.loadSavedSession(),
    ]);
  }

  @override
  Widget build(BuildContext context) {
    final primary = Theme.of(context).colorScheme.primary;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Image.asset(
                'assets/icons/app_icon.png',
                width: 76,
                height: 76,
                excludeFromSemantics: true,
              ),
              const SizedBox(height: AppSpacing.md),
              Text(
                'MCU-Care',
                style: AppTypography.display(color: primary),
              ),
              const SizedBox(height: AppSpacing.md),
              SizedBox(
                width: AppSpacing.lg,
                height: AppSpacing.lg,
                child: CircularProgressIndicator(
                  strokeWidth: 2.2,
                  valueColor: AlwaysStoppedAnimation<Color>(primary),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
