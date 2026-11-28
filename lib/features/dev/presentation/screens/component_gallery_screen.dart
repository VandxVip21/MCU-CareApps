import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/constants/app_radius.dart';
import '../../../../core/constants/app_spacing.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_chip.dart';
import '../../../../core/widgets/app_search_field.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../../core/widgets/auth_segment_tabs.dart';
import '../../../../core/widgets/category_tile.dart';
import '../../../../core/widgets/initials_avatar.dart';
import '../../../../core/widgets/otp_input.dart';
import '../../../../core/widgets/package_card.dart';
import '../../../../core/widgets/section_header.dart';
import '../../../../core/widgets/stat_trio.dart';

/// Layar Galeri Komponen & Preview Layar (khusus mode debug, rute `/dev/gallery`).
class ComponentGalleryScreen extends StatefulWidget {
  const ComponentGalleryScreen({
    super.key,
    this.initialTabIndex = 0,
    this.hideGalleryBar = false,
  });

  /// `0` = Komponen, `1` = Preview Home, `2` = Preview Detail, `3` = Preview Booking.
  final int initialTabIndex;

  /// Khusus pratinjau penuh tanpa bar tab galeri (misal saat perbandingan visual).
  final bool hideGalleryBar;

  @override
  State<ComponentGalleryScreen> createState() => _ComponentGalleryScreenState();
}

class _ComponentGalleryScreenState extends State<ComponentGalleryScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(
      length: 4,
      vsync: this,
      initialIndex: widget.initialTabIndex.clamp(0, 3),
    );
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final primary = Theme.of(context).colorScheme.primary;

    if (widget.hideGalleryBar) {
      return switch (widget.initialTabIndex.clamp(0, 3)) {
        1 => const _HomePreviewView(),
        2 => const _DetailPreviewView(),
        3 => const _BookingPreviewView(),
        _ => const _ComponentsShowcaseView(),
      };
    }

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.surface,
        title: Text('Galeri Komponen (Debug)', style: AppTypography.title()),
        bottom: TabBar(
          controller: _tabController,
          isScrollable: true,
          tabAlignment: TabAlignment.start,
          labelColor: primary,
          unselectedLabelColor: AppColors.textSecondary,
          indicatorColor: primary,
          labelStyle: AppTypography.label(fontWeight: FontWeight.w700),
          unselectedLabelStyle: AppTypography.label(),
          tabs: const [
            Tab(text: 'Komponen'),
            Tab(text: 'Preview Home'),
            Tab(text: 'Preview Detail'),
            Tab(text: 'Preview Booking'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: const [
          _ComponentsShowcaseView(),
          _HomePreviewView(),
          _DetailPreviewView(),
          _BookingPreviewView(),
        ],
      ),
    );
  }
}

// =============================================================================
// TAB 0: SEMUA KOMPONEN DALAM SEMUA KEADAAN
// =============================================================================
class _ComponentsShowcaseView extends StatefulWidget {
  const _ComponentsShowcaseView();

  @override
  State<_ComponentsShowcaseView> createState() =>
      _ComponentsShowcaseViewState();
}

class _ComponentsShowcaseViewState extends State<_ComponentsShowcaseView> {
  final _searchFilledController = TextEditingController(text: 'Executive');
  final _fieldFilledController = TextEditingController(text: 'Budi Pratama');
  int _segmentIndex = 0;

  @override
  void dispose() {
    _searchFilledController.dispose();
    _fieldFilledController.dispose();
    super.dispose();
  }

  Widget _groupTitle(String title) {
    return Padding(
      padding: const EdgeInsets.only(
        top: AppSpacing.xl,
        bottom: AppSpacing.sm,
      ),
      child: Text(title, style: AppTypography.title()),
    );
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: AppSpacing.authPagePadding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _groupTitle('AppButton (Primary & Outline)'),
          AppButton(label: 'Primary Normal', onPressed: () {}),
          const SizedBox(height: AppSpacing.xs),
          const AppButton(label: 'Primary Loading', isLoading: true, onPressed: null),
          const SizedBox(height: AppSpacing.xs),
          const AppButton(label: 'Primary Disabled', onPressed: null),
          const SizedBox(height: AppSpacing.sm),
          AppButton(
            label: 'Outline Normal',
            variant: AppButtonVariant.outline,
            onPressed: () {},
          ),
          const SizedBox(height: AppSpacing.xs),
          const AppButton(
            label: 'Outline Loading',
            variant: AppButtonVariant.outline,
            isLoading: true,
            onPressed: null,
          ),
          const SizedBox(height: AppSpacing.xs),
          const AppButton(
            label: 'Outline Disabled',
            variant: AppButtonVariant.outline,
            onPressed: null,
          ),

          _groupTitle('AppTextField'),
          const AppTextField(
            label: 'Input Normal',
            hintText: 'Masukkan teks...',
          ),
          const SizedBox(height: AppSpacing.sm),
          AppTextField(
            label: 'Input Terisi',
            controller: _fieldFilledController,
          ),
          const SizedBox(height: AppSpacing.sm),
          const AppTextField(
            label: 'Input Error',
            hintText: 'Contoh error',
            errorText: 'Kolom wajib diisi dengan benar',
          ),
          const SizedBox(height: AppSpacing.sm),
          const AppTextField(
            label: 'Input Disabled',
            hintText: 'Tidak dapat diubah',
            enabled: false,
          ),

          _groupTitle('AuthSegmentTabs'),
          AuthSegmentTabs(
            activeIndex: _segmentIndex,
            onChanged: (i) => setState(() => _segmentIndex = i),
          ),

          _groupTitle('OtpInput (Normal & Error)'),
          OtpInput(onChanged: (_) {}),
          const SizedBox(height: AppSpacing.sm),
          OtpInput(hasError: true, onChanged: (_) {}),

          _groupTitle('InitialsAvatar'),
          const Wrap(
            spacing: AppSpacing.sm,
            children: [
              InitialsAvatar(name: 'Budi Pratama'),
              InitialsAvatar(name: 'Siti Rahmawati'),
              InitialsAvatar(name: 'Ahmad'),
            ],
          ),

          _groupTitle('AppSearchField (Normal, Terisi, Disabled)'),
          const AppSearchField(hintText: 'Cari paket MCU...'),
          const SizedBox(height: AppSpacing.sm),
          AppSearchField(
            controller: _searchFilledController,
            onChanged: (_) => setState(() {}),
          ),
          const SizedBox(height: AppSpacing.sm),
          const AppSearchField(hintText: 'Pencarian nonaktif', enabled: false),

          _groupTitle('SectionHeader'),
          SectionHeader(
            title: 'Kategori',
            actionLabel: 'Lihat semua',
            onActionTap: () {},
          ),
          const SizedBox(height: AppSpacing.sm),
          const SectionHeader(title: 'Paket Populer'),

          _groupTitle('CategoryTile (Normal, Selected, Disabled)'),
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.sm,
            children: [
              CategoryTile(
                label: 'Basic',
                icon: LucideIcons.stethoscope,
                onTap: () {},
              ),
              CategoryTile(
                label: 'Executive',
                icon: LucideIcons.heartPulse,
                isSelected: true,
                onTap: () {},
              ),
              const CategoryTile(
                label: 'Nonaktif',
                icon: LucideIcons.shieldCheck,
                enabled: false,
              ),
            ],
          ),

          _groupTitle('PackageCard (Diskon, Normal, Disabled)'),
          PackageCard(
            name: 'MCU Executive Gold',
            subtitle: 'Pemeriksaan Menyeluruh',
            durationLabel: '± 3 jam',
            priceLabel: 'Rp 1.450.000',
            originalPriceLabel: 'Rp 1.800.000',
            icon: LucideIcons.heartPulse,
            onTap: () {},
          ),
          const SizedBox(height: AppSpacing.md),
          PackageCard(
            name: 'MCU Basic Sehat',
            subtitle: 'Skrining Rutin Tahunan',
            durationLabel: '± 1,5 jam',
            priceLabel: 'Rp 450.000',
            icon: LucideIcons.stethoscope,
            onTap: () {},
          ),
          const SizedBox(height: AppSpacing.md),
          const PackageCard(
            name: 'MCU Korporat Khusus',
            subtitle: 'Sementara Tidak Tersedia',
            durationLabel: '± 2 jam',
            priceLabel: 'Rp 890.000',
            icon: LucideIcons.briefcaseMedical,
            enabled: false,
          ),

          _groupTitle('StatTrio'),
          const StatTrio(
            first: StatTrioItem(
              icon: LucideIcons.mapPin,
              value: '5 Pos',
              label: 'Pemeriksaan',
            ),
            second: StatTrioItem(
              icon: LucideIcons.clock,
              value: '± 3 Jam',
              label: 'Estimasi',
            ),
            third: StatTrioItem(
              icon: LucideIcons.utensilsCrossed,
              value: '10–12 Jam',
              label: 'Puasa',
            ),
          ),

          _groupTitle('AppChip (Normal, Selected, Sisa Kuota, Penuh)'),
          Wrap(
            spacing: AppSpacing.xs,
            runSpacing: AppSpacing.xs,
            children: [
              AppChip(label: '08:30', subtitle: 'Tersedia', onTap: () {}),
              AppChip(
                label: '09:30',
                subtitle: 'Dipilih',
                isSelected: true,
                onTap: () {},
              ),
              AppChip(
                label: '10:30',
                subtitle: 'Sisa 2',
                subtitleHighlight: true,
                onTap: () {},
              ),
              const AppChip(
                label: '11:30',
                subtitle: 'Penuh',
                enabled: false,
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.xxl),
        ],
      ),
    );
  }
}

// =============================================================================
// TAB 1: PREVIEW HOME (DIBANDINGKAN LANGSUNG DENGAN GAMBAR REFERENSI HOME)
// =============================================================================
class _HomePreviewView extends StatefulWidget {
  const _HomePreviewView();

  @override
  State<_HomePreviewView> createState() => _HomePreviewViewState();
}

class _HomePreviewViewState extends State<_HomePreviewView> {
  final _searchController = TextEditingController();
  int _selectedCategory = -1;

  static const _categories = [
    (label: 'Basic', icon: LucideIcons.stethoscope),
    (label: 'Executive', icon: LucideIcons.heartPulse),
    (label: 'Pra-Nikah', icon: LucideIcons.shieldCheck),
    (label: 'Korporat', icon: LucideIcons.briefcaseMedical),
  ];

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.screenHorizontal,
            AppSpacing.md,
            AppSpacing.screenHorizontal,
            AppSpacing.xl,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Baris atas: Avatar inisial kiri + lonceng kanan
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const InitialsAvatar(name: 'Budi Pratama'),
                  IconButton(
                    tooltip: 'Notifikasi',
                    onPressed: () {},
                    icon: const Icon(
                      LucideIcons.bell,
                      size: AppSpacing.xl,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.xs),

              // Sapaan dua bobot mengikuti "Hello Hamza !" pada gambar referensi
              Text.rich(
                TextSpan(
                  children: [
                    TextSpan(
                      text: 'Halo ',
                      style: AppTypography.greeting(
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    TextSpan(
                      text: 'Budi !',
                      style: AppTypography.greeting(
                        fontWeight: FontWeight.w300,
                        color: AppColors.textHint,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.sm),

              // AppSearchField + tombol filter di kanan
              Row(
                children: [
                  Expanded(
                    child: AppSearchField(
                      controller: _searchController,
                      hintText: 'Cari paket MCU...',
                      onChanged: (_) => setState(() {}),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  SizedBox(
                    width: AppSpacing.minTapTarget,
                    height: AppSpacing.minTapTarget,
                    child: IconButton(
                      tooltip: 'Filter paket',
                      onPressed: () {},
                      icon: const Icon(
                        LucideIcons.slidersHorizontal,
                        size: AppSpacing.xl,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.xl),

              // SectionHeader "Kategori" + 4 CategoryTile (Basic, Executive, Pra-Nikah, Korporat)
              SectionHeader(
                title: 'Kategori',
                actionLabel: 'Lihat semua',
                onActionTap: () {},
              ),
              const SizedBox(height: AppSpacing.md),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                clipBehavior: Clip.none,
                child: Row(
                  children: List.generate(_categories.length, (index) {
                    final item = _categories[index];
                    final isLast = index == _categories.length - 1;
                    return Padding(
                      padding: EdgeInsets.only(
                        right: isLast ? 0 : AppSpacing.sm,
                      ),
                      child: CategoryTile(
                        label: item.label,
                        icon: item.icon,
                        isSelected: _selectedCategory == index,
                        onTap: () => setState(() {
                          _selectedCategory =
                              _selectedCategory == index ? -1 : index;
                        }),
                      ),
                    );
                  }),
                ),
              ),
              const SizedBox(height: AppSpacing.xl),

              // SectionHeader "Paket Populer" + daftar PackageCard
              const SectionHeader(title: 'Paket Populer'),
              const SizedBox(height: AppSpacing.md),
              PackageCard(
                name: 'MCU Executive Gold',
                subtitle: 'Pemeriksaan Lengkap & Jantung',
                durationLabel: '± 3 jam',
                priceLabel: 'Rp 1.450.000',
                originalPriceLabel: 'Rp 1.800.000',
                icon: LucideIcons.heartPulse,
                onTap: () {},
              ),
              const SizedBox(height: AppSpacing.md),
              PackageCard(
                name: 'MCU Silver Rutin',
                subtitle: 'Darah Lengkap, Ginjal & Hati',
                durationLabel: '± 2 jam',
                priceLabel: 'Rp 750.000',
                originalPriceLabel: 'Rp 920.000',
                icon: LucideIcons.stethoscope,
                onTap: () {},
              ),
              const SizedBox(height: AppSpacing.md),
              PackageCard(
                name: 'MCU Pra-Nikah',
                subtitle: 'Skrining Kesehatan Pasangan',
                durationLabel: '± 2 jam',
                priceLabel: 'Rp 1.150.000',
                originalPriceLabel: 'Rp 1.350.000',
                icon: LucideIcons.shieldCheck,
                onTap: () {},
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// =============================================================================
// TAB 2: PREVIEW DETAIL PAKET (GAYA KONSISTEN DENGAN HOME)
// =============================================================================
class _DetailPreviewView extends StatelessWidget {
  const _DetailPreviewView();

  static const List<({String station, List<String> tests})> _stations = [
    (
      station: '1. Pendaftaran & Tanda Vital',
      tests: ['Verifikasi E-Tiket QR', 'Tekanan Darah & Nadi', 'Indeks Massa Tubuh (IMT)'],
    ),
    (
      station: '2. Laboratorium Darah & Urine',
      tests: ['Hematologi Lengkap', 'Profil Lipid (Kolesterol Total, LDL, HDL)', 'Gula Darah Puasa & HbA1c', 'Fungsi Hati & Ginjal', 'Urine Lengkap'],
    ),
    (
      station: '3. Radiologi & Jantung',
      tests: ['Rontgen Thorax PA', 'Rekam Jantung (EKG 12 Lead)'],
    ),
    (
      station: '4. Pemeriksaan Fisik & Review Dokter',
      tests: ['Pemeriksaan Dokter Umum', 'Kesimpulan Fit to Work & Saran Medis'],
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final primary = Theme.of(context).colorScheme.primary;
    final softBg = AppColors.softFromPrimary(primary);

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.screenHorizontal,
            AppSpacing.sm,
            AppSpacing.screenHorizontal,
            AppSpacing.xl,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Tombol kembali + judul
              Row(
                children: [
                  SizedBox(
                    width: AppSpacing.minTapTarget,
                    height: AppSpacing.minTapTarget,
                    child: IconButton(
                      tooltip: 'Kembali',
                      padding: EdgeInsets.zero,
                      alignment: Alignment.centerLeft,
                      onPressed: () {},
                      icon: const Icon(
                        LucideIcons.arrowLeft,
                        size: AppSpacing.lg,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ),
                  Text('Detail Paket', style: AppTypography.title()),
                ],
              ),
              const SizedBox(height: AppSpacing.md),

              // Ikon paket besar + nama + harga & harga coret
              Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Container(
                    width: 76,
                    height: 76,
                    decoration: BoxDecoration(
                      color: softBg,
                      borderRadius: AppRadius.cardAll,
                    ),
                    child: Icon(
                      LucideIcons.heartPulse,
                      size: AppSpacing.xxl,
                      color: primary,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'MCU Executive Gold',
                          style: AppTypography.sectionTitle(),
                        ),
                        const SizedBox(height: AppSpacing.xxs),
                        Text(
                          'Kategori Executive',
                          style: AppTypography.caption(
                            color: AppColors.textSecondary,
                          ),
                        ),
                        const SizedBox(height: AppSpacing.xs),
                        Wrap(
                          crossAxisAlignment: WrapCrossAlignment.center,
                          spacing: AppSpacing.xs,
                          children: [
                            Text(
                              'Rp 1.450.000',
                              style: AppTypography.title(color: primary),
                            ),
                            Text(
                              'Rp 1.800.000',
                              style: AppTypography.caption(
                                color: AppColors.textHint,
                              ).copyWith(
                                decoration: TextDecoration.lineThrough,
                                decorationColor: AppColors.textHint,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.xl),

              // StatTrio (jumlah pos, estimasi durasi, puasa)
              const StatTrio(
                first: StatTrioItem(
                  icon: LucideIcons.mapPin,
                  value: '4 Pos',
                  label: 'Alur MCU',
                ),
                second: StatTrioItem(
                  icon: LucideIcons.clock,
                  value: '± 3 Jam',
                  label: 'Durasi',
                ),
                third: StatTrioItem(
                  icon: LucideIcons.utensilsCrossed,
                  value: '10–12 Jam',
                  label: 'Puasa',
                ),
              ),
              const SizedBox(height: AppSpacing.xl),

              // Bagian "Tentang Paket"
              const SectionHeader(title: 'Tentang Paket'),
              const SizedBox(height: AppSpacing.xs),
              Text(
                'Paket pemeriksaan kesehatan komprehensif untuk mendeteksi dini '
                'risiko metabolik, kardiovaskular, fungsi organ vital, serta '
                'evaluasi kebugaran kerja bersama dokter MCU.',
                style: AppTypography.body(color: AppColors.textSecondary),
              ),
              const SizedBox(height: AppSpacing.xl),

              // Bagian "Isi Pemeriksaan" berupa daftar pos berurutan
              const SectionHeader(title: 'Isi Pemeriksaan'),
              const SizedBox(height: AppSpacing.md),
              ..._stations.map(
                (group) => Padding(
                  padding: const EdgeInsets.only(bottom: AppSpacing.md),
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(AppSpacing.md),
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: AppRadius.xlAll,
                      boxShadow: AppSpacing.floatingCardShadow,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          group.station,
                          style: AppTypography.body(
                            fontWeight: FontWeight.w700,
                            color: primary,
                          ),
                        ),
                        const SizedBox(height: AppSpacing.xs),
                        ...group.tests.map(
                          (test) => Padding(
                            padding: const EdgeInsets.only(
                              top: AppSpacing.labelGap,
                            ),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Icon(
                                  LucideIcons.check,
                                  size: AppSpacing.iconSm,
                                  color: primary,
                                ),
                                const SizedBox(width: AppSpacing.xs),
                                Expanded(
                                  child: Text(
                                    test,
                                    style: AppTypography.body(),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
      // Bar bawah menempel berisi harga & tombol "Pesan"
      bottomNavigationBar: Container(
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
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Total Harga',
                        style: AppTypography.caption(
                          color: AppColors.textSecondary,
                        ),
                      ),
                      Text(
                        'Rp 1.450.000',
                        style: AppTypography.title(color: primary),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: AppButton(
                    label: 'Pesan',
                    onPressed: () {},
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

// =============================================================================
// TAB 3: PREVIEW BOOKING (GAYA KONSISTEN DENGAN HOME)
// =============================================================================
class _BookingPreviewView extends StatefulWidget {
  const _BookingPreviewView();

  @override
  State<_BookingPreviewView> createState() => _BookingPreviewViewState();
}

class _BookingPreviewViewState extends State<_BookingPreviewView> {
  int _selectedDateIndex = 0;
  int _selectedSessionIndex = 0;

  static const _dates = [
    (day: 'Sen', date: '24 Nov'),
    (day: 'Sel', date: '25 Nov'),
    (day: 'Rab', date: '26 Nov'),
    (day: 'Kam', date: '27 Nov'),
    (day: 'Jum', date: '28 Nov'),
  ];

  static const _sessions = [
    (time: '07:30 – 08:30', note: 'Sisa 2', full: false, lowQuota: true),
    (time: '08:30 – 09:30', note: 'Tersedia', full: false, lowQuota: false),
    (time: '09:30 – 10:30', note: 'Penuh', full: true, lowQuota: false),
    (time: '10:30 – 11:30', note: 'Sisa 1', full: false, lowQuota: true),
    (time: '13:00 – 14:00', note: 'Tersedia', full: false, lowQuota: false),
  ];

  @override
  Widget build(BuildContext context) {
    final primary = Theme.of(context).colorScheme.primary;
    final softBg = AppColors.softFromPrimary(primary);
    final selectedDate = _dates[_selectedDateIndex];
    final selectedSession = _sessions[_selectedSessionIndex];

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.screenHorizontal,
            AppSpacing.md,
            AppSpacing.screenHorizontal,
            AppSpacing.xl,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Pilih Jadwal', style: AppTypography.display()),
              const SizedBox(height: AppSpacing.labelGap),
              Text(
                'Tentukan tanggal dan sesi kedatangan Medical Check-Up Anda.',
                style: AppTypography.body(color: AppColors.textSecondary),
              ),
              const SizedBox(height: AppSpacing.xl),

              // Deret AppChip tanggal geser horizontal
              const SectionHeader(title: 'Tanggal'),
              const SizedBox(height: AppSpacing.sm),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                clipBehavior: Clip.none,
                child: Row(
                  children: List.generate(_dates.length, (index) {
                    final item = _dates[index];
                    final isLast = index == _dates.length - 1;
                    return Padding(
                      padding: EdgeInsets.only(
                        right: isLast ? 0 : AppSpacing.xs,
                      ),
                      child: AppChip(
                        label: item.date,
                        subtitle: item.day,
                        isSelected: _selectedDateIndex == index,
                        onTap: () =>
                            setState(() => _selectedDateIndex = index),
                      ),
                    );
                  }),
                ),
              ),
              const SizedBox(height: AppSpacing.xl),

              // Kelompok AppChip sesi (slot penuh disabled "Penuh", sisa kecil "Sisa N")
              const SectionHeader(title: 'Sesi Kedatangan'),
              const SizedBox(height: AppSpacing.sm),
              Wrap(
                spacing: AppSpacing.xs,
                runSpacing: AppSpacing.xs,
                children: List.generate(_sessions.length, (index) {
                  final slot = _sessions[index];
                  return AppChip(
                    label: slot.time,
                    subtitle: slot.note,
                    isSelected: _selectedSessionIndex == index,
                    enabled: !slot.full,
                    subtitleHighlight: slot.lowQuota,
                    onTap: slot.full
                        ? null
                        : () => setState(() => _selectedSessionIndex = index),
                  );
                }),
              ),
              const SizedBox(height: AppSpacing.xl),

              // Kartu ringkasan (paket, tanggal & sesi, total harga)
              Container(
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
                    Text('Ringkasan Booking', style: AppTypography.title()),
                    const SizedBox(height: AppSpacing.md),
                    _SummaryRow(
                      label: 'Paket MCU',
                      value: 'MCU Executive Gold',
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    _SummaryRow(
                      label: 'Jadwal',
                      value:
                          '${selectedDate.day}, ${selectedDate.date} • ${selectedSession.time}',
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    const Divider(),
                    const SizedBox(height: AppSpacing.sm),
                    _SummaryRow(
                      label: 'Total Harga',
                      value: 'Rp 1.450.000',
                      valueColor: primary,
                      boldValue: true,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.md),

              // Kotak info "Pembayaran dilakukan di klinik"
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(AppSpacing.md),
                decoration: BoxDecoration(
                  color: softBg,
                  borderRadius: AppRadius.lgAll,
                  border: Border.all(
                    color: primary.withValues(alpha: 0.25),
                    width: 1,
                  ),
                ),
                child: Row(
                  children: [
                    Icon(
                      LucideIcons.info,
                      size: AppSpacing.iconMd,
                      color: primary,
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: Text(
                        'Pembayaran dilakukan di klinik',
                        style: AppTypography.body(
                          color: primary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.xl),

              // Tombol "Konfirmasi Booking"
              AppButton(
                label: 'Konfirmasi Booking',
                onPressed: () {},
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SummaryRow extends StatelessWidget {
  const _SummaryRow({
    required this.label,
    required this.value,
    this.valueColor,
    this.boldValue = false,
  });

  final String label;
  final String value;
  final Color? valueColor;
  final bool boldValue;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Text(
            label,
            style: AppTypography.body(color: AppColors.textSecondary),
          ),
        ),
        const SizedBox(width: AppSpacing.sm),
        Flexible(
          child: Text(
            value,
            textAlign: TextAlign.right,
            style: AppTypography.body(
              color: valueColor ?? AppColors.textPrimary,
              fontWeight: boldValue ? FontWeight.w700 : FontWeight.w600,
            ),
          ),
        ),
      ],
    );
  }
}
