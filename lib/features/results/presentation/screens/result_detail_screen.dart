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
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/booking_code_chip.dart';
import '../../../../core/widgets/empty_state.dart';
import '../../../../core/widgets/error_state.dart';
import '../../../../core/widgets/skeleton_box.dart';
import '../../../../core/widgets/status_badge.dart';
import '../../../auth/providers/auth_provider.dart';
import '../../../booking/providers/booking_provider.dart';
import '../../../clinic/providers/facility_provider.dart';
import '../../data/result_document_repository.dart';
import '../../models/result_models.dart';
import '../../providers/result_provider.dart';
import '../../utils/pdf_sharer.dart';

/// Layar Detail Hasil MCU (`/results/:bookingId`, di luar shell navigasi bawah).
///
/// Prinsip:
/// - Hanya menampilkan hasil `published` dari memori (tidak pernah disimpan ke disk).
/// - Aplikasi hanya menampilkan flag & kesimpulan dari server, tanpa menyimpulkan sendiri.
/// - PDF disusun di memori dan dibagikan lewat lembar bagikan sistem tanpa cache disk.
class ResultDetailScreen extends StatefulWidget {
  const ResultDetailScreen({
    super.key,
    required this.bookingId,
  });

  final String bookingId;

  @override
  State<ResultDetailScreen> createState() => _ResultDetailScreenState();
}

class _ResultDetailScreenState extends State<ResultDetailScreen> {
  ResultBundle? _bundle;
  bool _isLoading = true;
  bool _isSharingPdf = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadResult());
  }

  Future<void> _loadResult() async {
    if (!mounted) return;
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final patientId = context.read<AuthProvider>().currentPatient?.id ?? '';
      final bundle = await context.read<ResultProvider>().getPublishedResult(
            bookingId: widget.bookingId,
            patientId: patientId,
          );
      if (!mounted) return;
      setState(() {
        _bundle = bundle;
        _isLoading = false;
      });
      // Tandai hasil sudah dibuka (HANYA menyimpan bookingId di SharedPreferences).
      if (bundle != null) {
        await context.read<BookingProvider>().markResultViewed(bundle.bookingId);
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _errorMessage = e.toString().replaceFirst('Exception: ', '');
        _isLoading = false;
      });
    }
  }

  void _handleBack() {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(AppRoutes.results);
    }
  }

  Future<void> _handleDownloadOrSharePdf() async {
    final bundle = _bundle;
    if (bundle == null || _isSharingPdf) return;

    setState(() => _isSharingPdf = true);

    try {
      final documentRepo = context.read<ResultDocumentRepository>();
      final sharer = context.read<PdfSharer>();
      final bytes = await documentRepo.getResultPdf(bundle.bookingId);
      if (!mounted) return;
      await sharer.sharePdf(
        bytes: bytes,
        filename: 'Hasil-MCU-${bundle.bookingCode}.pdf',
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Gagal menyiapkan PDF hasil MCU. Silakan coba lagi.'),
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _isSharingPdf = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final primary = Theme.of(context).colorScheme.primary;
    final facility = context.watch<FacilityProvider>().activeFacility;
    final patient = context.watch<AuthProvider>().currentPatient;
    final bundle = _bundle;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: _buildBody(
          primary: primary,
          clinicDisplayName: facility?.displayName ?? 'MCU-Care',
          patientName: patient?.name ?? 'Pasien',
          nikMasked: patient?.nikMasked ?? '-',
        ),
      ),
      bottomNavigationBar: bundle == null
          ? null
          : Container(
              decoration: BoxDecoration(
                color: AppColors.surface,
                border: const Border(
                  top: BorderSide(color: AppColors.border, width: 1),
                ),
                boxShadow: AppSpacing.floatingCardShadow,
              ),
              child: SafeArea(
                top: false,
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.screenHorizontal,
                    vertical: AppSpacing.sm,
                  ),
                  child: AppButton(
                    label: 'Unduh / Bagikan PDF',
                    semanticLabel:
                        'Unduh atau bagikan hasil dalam bentuk PDF',
                    isLoading: _isSharingPdf,
                    onPressed: _handleDownloadOrSharePdf,
                  ),
                ),
              ),
            ),
    );
  }

  Widget _buildHeaderBar() {
    return Row(
      children: [
        SizedBox(
          width: AppSpacing.minTapTarget,
          height: AppSpacing.minTapTarget,
          child: IconButton(
            tooltip: 'Kembali',
            padding: EdgeInsets.zero,
            alignment: Alignment.centerLeft,
            onPressed: _handleBack,
            icon: const Icon(
              LucideIcons.arrowLeft,
              size: AppSpacing.lg,
              color: AppColors.textPrimary,
            ),
          ),
        ),
        Text('Detail Hasil', style: AppTypography.title()),
      ],
    );
  }

  Widget _buildBody({
    required Color primary,
    required String clinicDisplayName,
    required String patientName,
    required String nikMasked,
  }) {
    if (_isLoading) {
      return SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.screenHorizontal,
          AppSpacing.sm,
          AppSpacing.screenHorizontal,
          AppSpacing.xl,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildHeaderBar(),
            const SizedBox(height: AppSpacing.md),
            const SkeletonBox(height: 156),
            const SizedBox(height: AppSpacing.md),
            const SkeletonBox(height: 200),
            const SizedBox(height: AppSpacing.md),
            const SkeletonBox(height: 180),
          ],
        ),
      );
    }

    if (_errorMessage != null) {
      return Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.screenHorizontal,
              AppSpacing.sm,
              AppSpacing.screenHorizontal,
              0,
            ),
            child: _buildHeaderBar(),
          ),
          Expanded(
            child: ErrorState(
              message: _errorMessage!,
              onRetry: _loadResult,
            ),
          ),
        ],
      );
    }

    final bundle = _bundle;
    if (bundle == null) {
      return Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.screenHorizontal,
              AppSpacing.sm,
              AppSpacing.screenHorizontal,
              0,
            ),
            child: _buildHeaderBar(),
          ),
          Expanded(
            child: EmptyState(
              icon: LucideIcons.fileClock,
              title: 'Hasil Belum Tersedia',
              message:
                  'Hasil pemeriksaan hanya dapat dilihat setelah divalidasi dan diterbitkan oleh dokter.',
              actionLabel: 'Kembali',
              onAction: _handleBack,
            ),
          ),
        ],
      );
    }

    final attentionResults = bundle.attentionResults;
    final categorizedResults = bundle.resultsByCategory;

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.screenHorizontal,
        AppSpacing.sm,
        AppSpacing.screenHorizontal,
        AppSpacing.xl,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildHeaderBar(),
          const SizedBox(height: AppSpacing.md),

          // a. Header identitas & paket
          _ResultHeaderCard(
            clinicDisplayName: clinicDisplayName,
            bundle: bundle,
            patientName: patientName,
            nikMasked: nikMasked,
            primary: primary,
          ),

          // b. Banner revisi (HANYA tampil bila isRevised)
          if (bundle.isRevised && bundle.revisedAt != null) ...[
            const SizedBox(height: AppSpacing.md),
            _RevisionBanner(revisedAt: bundle.revisedAt!),
          ],
          const SizedBox(height: AppSpacing.md),

          // c. Kartu Kesimpulan Dokter (paling menonjol, di atas semua angka)
          _DoctorConclusionCard(conclusion: bundle.conclusion),

          // d. Bagian "Perlu Perhatian" (HANYA low, high, critical; disembunyikan bila kosong)
          if (attentionResults.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.xl),
            Text('Perlu Perhatian', style: AppTypography.sectionTitle()),
            const SizedBox(height: AppSpacing.sm),
            _AttentionResultsCard(items: attentionResults),
          ],

          // e. Bagian "Semua Hasil" (dikelompokkan per kategori dalam kartu)
          const SizedBox(height: AppSpacing.xl),
          Text('Semua Hasil', style: AppTypography.sectionTitle()),
          const SizedBox(height: AppSpacing.md),
          ...categorizedResults.entries.map(
            (entry) => Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.md),
              child: _CategoryResultsCard(
                category: entry.key,
                items: entry.value,
                primary: primary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ResultHeaderCard extends StatelessWidget {
  const _ResultHeaderCard({
    required this.clinicDisplayName,
    required this.bundle,
    required this.patientName,
    required this.nikMasked,
    required this.primary,
  });

  final String clinicDisplayName;
  final ResultBundle bundle;
  final String patientName;
  final String nikMasked;
  final Color primary;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: AppSpacing.cardPadding,
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: AppRadius.xlAll,
        boxShadow: AppSpacing.floatingCardShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            clinicDisplayName,
            style: AppTypography.label(
              color: primary,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: AppSpacing.xxs),
          Text(bundle.packageName, style: AppTypography.sectionTitle()),
          const SizedBox(height: AppSpacing.xxs),
          Text(
            AppFormatters.dateFull(bundle.examDate),
            style: AppTypography.caption(color: AppColors.textSecondary),
          ),
          const SizedBox(height: AppSpacing.xs),
          BookingCodeChip(code: bundle.bookingCode),
          const SizedBox(height: AppSpacing.sm),
          const Divider(),
          const SizedBox(height: AppSpacing.sm),
          Row(
            children: [
              Text(
                'Nama Pasien',
                style: AppTypography.body(color: AppColors.textSecondary),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Text(
                  patientName,
                  textAlign: TextAlign.right,
                  style: AppTypography.body(fontWeight: FontWeight.w600),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.xs),
          Row(
            children: [
              Text(
                'NIK',
                style: AppTypography.body(color: AppColors.textSecondary),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Text(
                  formatNikMasked(nikMasked),
                  textAlign: TextAlign.right,
                  style: AppTypography.number(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _RevisionBanner extends StatelessWidget {
  const _RevisionBanner({required this.revisedAt});

  final DateTime revisedAt;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: AppColors.statusInfoSoft,
        borderRadius: AppRadius.lgAll,
        border: Border.all(
          color: AppColors.statusInfoText.withValues(alpha: 0.25),
          width: 1,
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(
            LucideIcons.info,
            size: AppSpacing.iconMd,
            color: AppColors.statusInfoText,
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Text(
              'Hasil ini telah diperbarui oleh dokter pada ${AppFormatters.dateFull(revisedAt)}',
              style: AppTypography.body(
                color: AppColors.statusInfoText,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _DoctorConclusionCard extends StatelessWidget {
  const _DoctorConclusionCard({required this.conclusion});

  final MedicalConclusion conclusion;

  // TEKS CONTOH — wajib diverifikasi oleh klinik sebelum produksi.
  static const String _medicalDisclaimerExample =
      'Hasil ini tidak menggantikan konsultasi dokter. Hubungi klinik bila ada pertanyaan.';

  @override
  Widget build(BuildContext context) {
    final (Color bg, Color fg) = switch (conclusion.fitnessStatus) {
      FitnessStatus.fit => (AppColors.successSoft, AppColors.successText),
      FitnessStatus.fitWithNote => (
          AppColors.statusWarningSoft,
          AppColors.statusWarningText,
        ),
      FitnessStatus.unfit => (AppColors.errorSoft, AppColors.error),
    };

    return Container(
      width: double.infinity,
      padding: AppSpacing.cardPadding,
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: AppRadius.xlAll,
        border: Border.all(color: fg.withValues(alpha: 0.35), width: 1.4),
        boxShadow: AppSpacing.floatingCardShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'KESIMPULAN DOKTER',
            style: AppTypography.label(
              color: AppColors.textSecondary,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: AppSpacing.sm),

          // Status kelayakan besar dengan ikon + teks
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(AppSpacing.md),
            decoration: BoxDecoration(
              color: bg,
              borderRadius: AppRadius.lgAll,
            ),
            child: Row(
              children: [
                Icon(
                  conclusion.fitnessStatus.icon,
                  size: AppSpacing.xl,
                  color: fg,
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Text(
                    conclusion.fitnessStatus.label,
                    style: AppTypography.sectionTitle(color: fg),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.md),

          Text(
            'Ringkasan',
            style: AppTypography.label(
              color: AppColors.textSecondary,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: AppSpacing.xxs),
          Text(conclusion.summary, style: AppTypography.body()),
          const SizedBox(height: AppSpacing.md),

          Text(
            'Rekomendasi',
            style: AppTypography.label(
              color: AppColors.textSecondary,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: AppSpacing.xxs),
          Text(conclusion.recommendation, style: AppTypography.body()),
          const SizedBox(height: AppSpacing.md),
          const Divider(),
          const SizedBox(height: AppSpacing.sm),

          Text(
            'Divalidasi oleh ${conclusion.doctorName}, '
            '${AppFormatters.dateShort(conclusion.publishedAt)}',
            style: AppTypography.caption(
              color: AppColors.textPrimary,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            _medicalDisclaimerExample,
            style: AppTypography.caption(color: AppColors.textSecondary),
          ),
        ],
      ),
    );
  }
}

class _AttentionResultsCard extends StatelessWidget {
  const _AttentionResultsCard({required this.items});

  final List<McuResult> items;

  // TEKS CONTOH — wajib diverifikasi oleh klinik; tidak memberi saran pengobatan.
  static const String _criticalNoticeExample =
      'Hasil jauh di luar rentang rujukan. Mohon hubungi klinik untuk penjelasan dokter.';

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: AppSpacing.cardPadding,
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: AppRadius.xlAll,
        border: Border.all(
          color: AppColors.statusWarningText.withValues(alpha: 0.35),
          width: 1.2,
        ),
        boxShadow: AppSpacing.floatingCardShadow,
      ),
      child: Column(
        children: List.generate(items.length, (index) {
          final item = items[index];
          final isLast = index == items.length - 1;
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _ResultParameterRow(item: item, emphasize: true),
              if (item.flag == ResultFlag.critical) ...[
                const SizedBox(height: AppSpacing.xs),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(AppSpacing.sm),
                  decoration: BoxDecoration(
                    color: AppColors.errorSoft,
                    borderRadius: AppRadius.mdAll,
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(
                        LucideIcons.triangleAlert,
                        size: AppSpacing.iconSm,
                        color: AppColors.error,
                      ),
                      const SizedBox(width: AppSpacing.xs),
                      Expanded(
                        child: Text(
                          _criticalNoticeExample,
                          style: AppTypography.caption(
                            color: AppColors.error,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              if (!isLast) ...[
                const SizedBox(height: AppSpacing.sm),
                const Divider(),
                const SizedBox(height: AppSpacing.sm),
              ],
            ],
          );
        }),
      ),
    );
  }
}

class _CategoryResultsCard extends StatelessWidget {
  const _CategoryResultsCard({
    required this.category,
    required this.items,
    required this.primary,
  });

  final ResultCategory category;
  final List<McuResult> items;
  final Color primary;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: AppSpacing.cardPadding,
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: AppRadius.xlAll,
        boxShadow: AppSpacing.floatingCardShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            category.label,
            style: AppTypography.title(color: primary),
          ),
          const SizedBox(height: AppSpacing.md),
          ...List.generate(items.length, (index) {
            final item = items[index];
            final isLast = index == items.length - 1;
            return Column(
              children: [
                _ResultParameterRow(
                  item: item,
                  emphasize: item.flag.needsAttention,
                ),
                if (!isLast) ...[
                  const SizedBox(height: AppSpacing.sm),
                  const Divider(),
                  const SizedBox(height: AppSpacing.sm),
                ],
              ],
            );
          }),
        ],
      ),
    );
  }
}

class _ResultParameterRow extends StatelessWidget {
  const _ResultParameterRow({
    required this.item,
    required this.emphasize,
  });

  final McuResult item;
  final bool emphasize;

  @override
  Widget build(BuildContext context) {
    final valueColor = switch (item.flag) {
      ResultFlag.normal => AppColors.textPrimary,
      ResultFlag.low => AppColors.statusInfoText,
      ResultFlag.high => AppColors.statusWarningText,
      ResultFlag.critical => AppColors.error,
    };

    return Semantics(
      label: item.semanticsLabel(item.flag.label),
      excludeSemantics: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Text(
                  item.parameterName,
                  style: AppTypography.body(
                    fontWeight: emphasize ? FontWeight.w700 : FontWeight.w500,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              StatusBadge.fromResultFlag(item.flag),
            ],
          ),
          const SizedBox(height: AppSpacing.xxs),
          Text(
            item.displayValue,
            style: AppTypography.number(
              fontSize: emphasize ? 16 : 14,
              fontWeight: emphasize ? FontWeight.w700 : FontWeight.w600,
              color: valueColor,
            ),
          ),
          if (item.referenceDisplay != null) ...[
            const SizedBox(height: AppSpacing.xxs),
            Text(
              'Rujukan: ${item.referenceDisplay}',
              style: AppTypography.number(
                fontSize: 12,
                fontWeight: FontWeight.w400,
                color: AppColors.textSecondary,
              ),
            ),
          ],
        ],
      ),
    );
  }
}
