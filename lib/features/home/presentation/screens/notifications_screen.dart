import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../../core/constants/app_radius.dart';
import '../../../../core/constants/app_spacing.dart';
import '../../../../core/router/app_routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/utils/app_clock.dart';
import '../../../../core/widgets/empty_state.dart';
import '../../../../core/widgets/error_state.dart';
import '../../../../core/widgets/skeleton_box.dart';
import '../../../auth/providers/auth_provider.dart';
import '../../../clinic/providers/facility_provider.dart';
import '../../models/app_notification.dart';
import '../../providers/notification_provider.dart';

/// Layar Notifikasi (`/notifications`, di luar shell navigasi bawah).
///
/// Menampilkan notifikasi terkelompok ("Hari ini", "Kemarin", "Sebelumnya"),
/// ikon berdasarkan jenis, waktu relatif `id_ID`, titik belum dibaca, dan
/// aksi "Tandai semua dibaca".
class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key});

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  Future<void> _load() async {
    if (!mounted) return;
    final facilityId =
        context.read<FacilityProvider>().activeFacility?.id ?? '';
    final patientId = context.read<AuthProvider>().currentPatient?.id ?? '';
    await context.read<NotificationProvider>().loadNotifications(
          facilityId: facilityId,
          patientId: patientId,
        );
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<NotificationProvider>();
    final clock = context.read<AppClock>();
    final primary = Theme.of(context).colorScheme.primary;
    final canMarkAll = provider.unreadCount > 0 && !provider.isLoading;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.md,
                AppSpacing.sm,
                AppSpacing.md,
                AppSpacing.xs,
              ),
              child: Row(
                children: [
                  SizedBox(
                    width: AppSpacing.minTapTarget,
                    height: AppSpacing.minTapTarget,
                    child: IconButton(
                      tooltip: 'Kembali',
                      onPressed: () {
                        if (context.canPop()) {
                          context.pop();
                        } else {
                          context.go(AppRoutes.home);
                        }
                      },
                      icon: const Icon(
                        LucideIcons.arrowLeft,
                        size: AppSpacing.lg,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.xxs),
                  Expanded(
                    child: Text('Notifikasi', style: AppTypography.title()),
                  ),
                  TextButton(
                    style: TextButton.styleFrom(
                      minimumSize: const Size(
                        AppSpacing.minTapTarget,
                        AppSpacing.minTapTarget,
                      ),
                      foregroundColor: primary,
                      disabledForegroundColor: AppColors.textHint,
                    ),
                    onPressed: canMarkAll ? () => provider.markAllRead() : null,
                    child: Text(
                      'Tandai semua dibaca',
                      style: AppTypography.label(
                        color: canMarkAll ? primary : AppColors.textHint,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Expanded(child: _buildBody(provider, clock())),
          ],
        ),
      ),
    );
  }

  Widget _buildBody(NotificationProvider provider, DateTime now) {
    if (provider.isLoading && provider.items.isEmpty) {
      return ListView(
        padding: const EdgeInsets.all(AppSpacing.screenHorizontal),
        children: const [
          SkeletonBox(height: 88),
          SizedBox(height: AppSpacing.sm),
          SkeletonBox(height: 88),
          SizedBox(height: AppSpacing.sm),
          SkeletonBox(height: 88),
        ],
      );
    }

    if (provider.errorMessage != null) {
      return ErrorState(
        message: provider.errorMessage!,
        onRetry: _load,
      );
    }

    if (provider.items.isEmpty) {
      return const EmptyState(
        icon: LucideIcons.bellOff,
        title: 'Belum Ada Notifikasi',
        message: 'Informasi jadwal dan pengingat MCU Anda akan muncul di sini.',
      );
    }

    final groups = groupNotificationsByDate(provider.items, now);

    return RefreshIndicator(
      color: Theme.of(context).colorScheme.primary,
      onRefresh: _load,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.screenHorizontal,
          AppSpacing.xs,
          AppSpacing.screenHorizontal,
          AppSpacing.xl,
        ),
        children: [
          for (var g = 0; g < groups.length; g++) ...[
            if (g > 0) const SizedBox(height: AppSpacing.lg),
            Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.sm),
              child: Text(
                groups[g].label,
                style: AppTypography.label(
                  color: AppColors.textSecondary,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            for (var i = 0; i < groups[g].items.length; i++) ...[
              if (i > 0) const SizedBox(height: AppSpacing.sm),
              _NotificationTile(
                item: groups[g].items[i],
                now: now,
                onTap: () async {
                  final item = groups[g].items[i];
                  await provider.markAsRead(item.id);
                  final route = item.route;
                  if (route != null && route.isNotEmpty && mounted) {
                    context.push(route);
                  }
                },
              ),
            ],
          ],
        ],
      ),
    );
  }
}

class _NotificationTile extends StatelessWidget {
  const _NotificationTile({
    required this.item,
    required this.now,
    required this.onTap,
  });

  final AppNotification item;
  final DateTime now;
  final VoidCallback onTap;

  (IconData icon, Color bg, Color fg) _iconStyle(Color primary) {
    return switch (item.type) {
      NotificationType.resultPublished => (
          LucideIcons.fileCheck,
          AppColors.successSoft,
          AppColors.successText,
        ),
      NotificationType.stationTurn => (
          LucideIcons.bellRing,
          AppColors.statusInfoSoft,
          AppColors.statusInfoText,
        ),
      NotificationType.resultRevision => (
          LucideIcons.filePenLine,
          AppColors.statusWarningSoft,
          AppColors.statusWarningText,
        ),
      NotificationType.scheduleReminder => (
          LucideIcons.calendarClock,
          AppColors.softFromPrimary(primary),
          primary,
        ),
      NotificationType.general => (
          LucideIcons.info,
          AppColors.surfaceSoft,
          AppColors.textSecondary,
        ),
    };
  }

  @override
  Widget build(BuildContext context) {
    final primary = Theme.of(context).colorScheme.primary;
    final softBg = AppColors.softFromPrimary(primary);
    final (icon, iconBg, iconFg) = _iconStyle(primary);
    final timeLabel = formatRelativeNotificationTime(item.createdAt, now);

    return Semantics(
      button: true,
      label:
          '${item.isRead ? '' : 'Belum dibaca. '}${item.title}. ${item.body}. $timeLabel',
      child: Material(
        color: item.isRead ? AppColors.surface : softBg,
        borderRadius: AppRadius.lgAll,
        child: InkWell(
          borderRadius: AppRadius.lgAll,
          onTap: onTap,
          child: Container(
            constraints: const BoxConstraints(
              minHeight: AppSpacing.minTapTarget,
            ),
            padding: const EdgeInsets.all(AppSpacing.md),
            decoration: BoxDecoration(
              borderRadius: AppRadius.lgAll,
              border: Border.all(
                color: item.isRead
                    ? AppColors.border
                    : primary.withValues(alpha: 0.25),
                width: 1,
              ),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ExcludeSemantics(
                  child: Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: iconBg,
                      borderRadius: AppRadius.mdAll,
                    ),
                    child: Icon(icon, size: 20, color: iconFg),
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        item.title,
                        style: AppTypography.body(
                          fontWeight:
                              item.isRead ? FontWeight.w600 : FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.xxs),
                      Text(
                        item.body,
                        style: AppTypography.body(
                          color: AppColors.textSecondary,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      Text(
                        timeLabel,
                        style: AppTypography.caption(
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                if (!item.isRead) ...[
                  const SizedBox(width: AppSpacing.sm),
                  Container(
                    width: 10,
                    height: 10,
                    margin: const EdgeInsets.only(top: AppSpacing.xxs),
                    decoration: BoxDecoration(
                      color: primary,
                      shape: BoxShape.circle,
                    ),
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
