import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../../core/constants/app_radius.dart';
import '../../../../core/constants/app_spacing.dart';
import '../../../../core/router/app_routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/empty_state.dart';
import '../../../../core/widgets/error_state.dart';
import '../../../../core/widgets/skeleton_box.dart';
import '../../../../core/widgets/status_badge.dart';
import '../../../auth/providers/auth_provider.dart';
import '../../../booking/models/booking_models.dart';
import '../../../booking/providers/booking_provider.dart';
import '../../../clinic/providers/facility_provider.dart';
import '../../models/result_models.dart';
import '../../providers/result_provider.dart';

/// Tab Hasil (`/results` pada shell): menampilkan status validasi dokter (bila ada)
/// dan daftar ringkasan hasil MCU yang sudah `published`.
class ResultsListScreen extends StatefulWidget {
  const ResultsListScreen({super.key});

  @override
  State<ResultsListScreen> createState() => _ResultsListScreenState();
}

class _ResultsListScreenState extends State<ResultsListScreen> {
  BookingStatus? _lastObservedStatus;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadData());
  }

  Future<void> _loadData() async {
    if (!mounted) return;
    final facilityId =
        context.read<FacilityProvider>().activeFacility?.id ?? '';
    final patientId = context.read<AuthProvider>().currentPatient?.id ?? '';

    context.read<BookingProvider>().watchActiveBooking(
          facilityId: facilityId,
          patientId: patientId,
        );
    await context.read<ResultProvider>().loadSummaries(
          facilityId: facilityId,
          patientId: patientId,
        );
  }

  void _refreshIfNewlyPublished(BookingStatus? currentStatus) {
    if (_lastObservedStatus != currentStatus &&
        currentStatus == BookingStatus.published) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        _loadData();
      });
    }
    _lastObservedStatus = currentStatus;
  }

  @override
  Widget build(BuildContext context) {
    final primary = Theme.of(context).colorScheme.primary;
    final bookingProvider = context.watch<BookingProvider>();
    final resultProvider = context.watch<ResultProvider>();

    final activeBooking = bookingProvider.activeBooking;
    _refreshIfNewlyPublished(activeBooking?.status);

    final isAwaitingValidation =
        bookingProvider.blockingBooking?.status ==
            BookingStatus.awaitingValidation;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: RefreshIndicator(
          color: primary,
          onRefresh: _loadData,
          child: _buildBody(
            primary: primary,
            isAwaitingValidation: isAwaitingValidation,
            resultProvider: resultProvider,
          ),
        ),
      ),
    );
  }

  Widget _buildBody({
    required Color primary,
    required bool isAwaitingValidation,
    required ResultProvider resultProvider,
  }) {
    if (resultProvider.isLoadingSummaries && resultProvider.summaries.isEmpty) {
      return const SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(
          AppSpacing.screenHorizontal,
          AppSpacing.md,
          AppSpacing.screenHorizontal,
          AppSpacing.xl,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SkeletonBox(width: 120, height: 28, borderRadius: AppRadius.mdAll),
            SizedBox(height: AppSpacing.md),
            SkeletonBox(height: 124),
            SizedBox(height: AppSpacing.md),
            SkeletonBox(height: 124),
          ],
        ),
      );
    }

    if (resultProvider.summariesError != null &&
        resultProvider.summaries.isEmpty) {
      return ErrorState(
        message: resultProvider.summariesError!,
        onRetry: _loadData,
      );
    }

    final summaries = resultProvider.summaries;

    return SingleChildScrollView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.screenHorizontal,
        AppSpacing.md,
        AppSpacing.screenHorizontal,
        AppSpacing.xl,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Hasil', style: AppTypography.display()),
          const SizedBox(height: AppSpacing.md),

          // Kartu info validasi dokter (tanpa angka hasil apa pun)
          if (isAwaitingValidation) ...[
            const _AwaitingValidationBannerCard(),
            const SizedBox(height: AppSpacing.md),
          ],

          if (summaries.isEmpty)
            const EmptyState(
              icon: LucideIcons.fileHeart,
              title: 'Belum ada hasil',
              message: 'Hasil muncul di sini setelah divalidasi dokter.',
            )
          else
            ...List.generate(summaries.length, (index) {
              final item = summaries[index];
              final isLast = index == summaries.length - 1;
              return Padding(
                padding: EdgeInsets.only(bottom: isLast ? 0 : AppSpacing.md),
                child: _ResultSummaryCard(
                  summary: item,
                  onTap: () => context.push(
                    AppRoutes.resultDetailLocation(item.bookingId),
                  ),
                ),
              );
            }),
        ],
      ),
    );
  }
}

class _AwaitingValidationBannerCard extends StatelessWidget {
  const _AwaitingValidationBannerCard();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: AppSpacing.cardPadding,
      decoration: BoxDecoration(
        color: AppColors.statusWarningSoft,
        borderRadius: AppRadius.xlAll,
        border: Border.all(
          color: AppColors.statusWarningText.withValues(alpha: 0.25),
          width: 1,
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(
            LucideIcons.stethoscope,
            size: AppSpacing.xl,
            color: AppColors.statusWarningText,
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Hasil sedang divalidasi dokter',
                  style: AppTypography.body(
                    color: AppColors.statusWarningText,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: AppSpacing.xxs),
                Text(
                  'Hasil pemeriksaan Anda akan muncul di sini setelah divalidasi oleh dokter.',
                  style: AppTypography.caption(color: AppColors.textPrimary),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ResultSummaryCard extends StatelessWidget {
  const _ResultSummaryCard({
    required this.summary,
    required this.onTap,
  });

  final ResultSummary summary;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final attentionText = summary.abnormalCount > 0
        ? '${summary.abnormalCount} parameter perlu perhatian'
        : null;

    return Semantics(
      button: true,
      label:
          '${summary.packageName}, ${AppFormatters.dateFull(summary.examDate)}, '
          '${summary.fitnessStatus.label}'
          '${attentionText != null ? ', $attentionText' : ''}',
      child: Container(
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: AppRadius.xlAll,
          boxShadow: AppSpacing.floatingCardShadow,
        ),
        child: Material(
          color: Colors.transparent,
          borderRadius: AppRadius.xlAll,
          child: InkWell(
            borderRadius: AppRadius.xlAll,
            onTap: onTap,
            child: Container(
              constraints: const BoxConstraints(
                minHeight: AppSpacing.minTapTarget,
              ),
              padding: AppSpacing.cardPadding,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              summary.packageName,
                              style: AppTypography.body(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: AppSpacing.xxs),
                            Text(
                              AppFormatters.dateFull(summary.examDate),
                              style: AppTypography.caption(
                                color: AppColors.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: AppSpacing.xs),
                      const Icon(
                        LucideIcons.chevronRight,
                        size: AppSpacing.lg,
                        color: AppColors.textSecondary,
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Wrap(
                    spacing: AppSpacing.xs,
                    runSpacing: AppSpacing.xs,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      StatusBadge.fromFitnessStatus(summary.fitnessStatus),
                      if (attentionText != null)
                        Text(
                          attentionText,
                          style: AppTypography.caption(
                            color: AppColors.statusWarningText,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
