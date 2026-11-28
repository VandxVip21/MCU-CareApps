import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../../core/constants/app_spacing.dart';
import '../../../../core/router/app_routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../auth/providers/auth_provider.dart';
import '../../providers/facility_provider.dart';

/// Layar transisi untuk menangani tautan klinik `/k/:code`.
///
/// Memilih klinik secara otomatis lewat [FacilityProvider.setByCode] lalu
/// mengarahkan ke halaman Masuk, atau ke Pilih Klinik beserta pesan galat
/// bila kode tidak ditemukan / klinik sedang nonaktif.
class ClinicLinkScreen extends StatefulWidget {
  const ClinicLinkScreen({
    super.key,
    required this.code,
  });

  final String code;

  @override
  State<ClinicLinkScreen> createState() => _ClinicLinkScreenState();
}

class _ClinicLinkScreenState extends State<ClinicLinkScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _resolveClinic());
  }

  Future<void> _resolveClinic() async {
    if (!mounted) return;
    final facilityProvider = context.read<FacilityProvider>();
    final authProvider = context.read<AuthProvider>();
    final previousFacilityId = facilityProvider.activeFacility?.id;

    try {
      final facility = await facilityProvider.setByCode(widget.code);
      if (!mounted) return;

      if (authProvider.isAuthenticated &&
          previousFacilityId != null &&
          previousFacilityId != facility.id) {
        await authProvider.logout();
        if (!mounted) return;
      }

      context.go(AppRoutes.login);
    } on FacilitySelectionException catch (e) {
      await facilityProvider.clearWithError(e.message);
      if (!mounted) return;
      context.go(AppRoutes.selectClinic);
    } catch (_) {
      await facilityProvider.clearWithError('Kode klinik tidak ditemukan.');
      if (!mounted) return;
      context.go(AppRoutes.selectClinic);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const CircularProgressIndicator(),
                const SizedBox(height: AppSpacing.md),
                Text(
                  'Membuka klinik ${widget.code.trim().toUpperCase()}...',
                  style: AppTypography.body(color: AppColors.textSecondary),
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
