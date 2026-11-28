import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../constants/app_spacing.dart';
import '../theme/app_colors.dart';

/// Persistent Bottom Navigation Shell untuk 4 tab utama MCU-Care:
/// 1. Beranda & Katalog Paket MCU
/// 2. Booking, E-Tiket QR & Checklist Persiapan
/// 3. Live MCU Tracker
/// 4. Hasil Digital & Grafik Tren
class MainShellScaffold extends StatelessWidget {
  const MainShellScaffold({
    super.key,
    required this.navigationShell,
  });

  final StatefulNavigationShell navigationShell;

  void _onDestinationSelected(int index) {
    navigationShell.goBranch(
      index,
      initialLocation: index == navigationShell.currentIndex,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: navigationShell,
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: AppColors.surface,
          border: const Border(
            top: BorderSide(color: AppColors.border, width: 1),
          ),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF0F172A).withValues(alpha: 0.04),
              blurRadius: 16,
              offset: const Offset(0, -4),
            ),
          ],
        ),
        child: SafeArea(
          top: false,
          child: NavigationBar(
            selectedIndex: navigationShell.currentIndex,
            onDestinationSelected: _onDestinationSelected,
            animationDuration: AppSpacing.animNormal,
            destinations: const [
              NavigationDestination(
                icon: Icon(LucideIcons.home),
                selectedIcon: Icon(LucideIcons.home),
                label: 'Beranda',
                tooltip: 'Beranda dan Katalog Paket MCU',
              ),
              NavigationDestination(
                icon: Icon(LucideIcons.qrCode),
                selectedIcon: Icon(LucideIcons.qrCode),
                label: 'E-Tiket',
                tooltip: 'Jadwal, E-Tiket QR, dan Checklist Persiapan',
              ),
              NavigationDestination(
                icon: Icon(LucideIcons.activity),
                selectedIcon: Icon(LucideIcons.activity),
                label: 'Tracker',
                tooltip: 'Live MCU Tracker',
              ),
              NavigationDestination(
                icon: Icon(LucideIcons.fileHeart),
                selectedIcon: Icon(LucideIcons.fileHeart),
                label: 'Hasil',
                tooltip: 'Hasil Digital dan Grafik Tren MCU',
              ),
            ],
          ),
        ),
      ),
    );
  }
}
