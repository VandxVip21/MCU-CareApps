import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/constants/app_spacing.dart';
import '../../../../core/router/app_routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';
import '../widgets/auth_header_parts.dart';

/// Halaman placeholder untuk Syarat & Ketentuan (`/terms`) dan Kebijakan Privasi (`/privacy`).
class LegalDocumentScreen extends StatelessWidget {
  const LegalDocumentScreen({
    super.key,
    required this.title,
  });

  final String title;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: AppSpacing.authPagePadding,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              AuthBackButton(
                onPressed: () {
                  if (context.canPop()) {
                    context.pop();
                  } else {
                    context.go(AppRoutes.register);
                  }
                },
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(title, style: AppTypography.display()),
              const SizedBox(height: AppSpacing.md),
              Text(
                'Konten akan diisi sebelum rilis.',
                style: AppTypography.body(color: AppColors.textSecondary),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
