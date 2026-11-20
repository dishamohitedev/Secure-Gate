import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/localization/app_translations.dart';
import '../../core/notifications/alerts_manager.dart';
import '../../core/theme/tokens.dart';
import '../../data/repositories/providers.dart';
import '../../shared/widgets/hold_sos_button.dart';
import '../home/home_tab.dart';
import '../entry/entry_tab.dart';
import '../prereg/prereg_tab.dart';
import '../logbook/logbook_tab.dart';
import '../lockers/lockers_tab.dart';
import '../vendors/vendors_tab.dart';
import '../analytics/analytics_tab.dart';
import '../emergency/emergency_sheet.dart';

class ShellScreen extends ConsumerStatefulWidget {
  const ShellScreen({super.key});

  @override
  ConsumerState<ShellScreen> createState() => _ShellScreenState();
}

class _ShellScreenState extends ConsumerState<ShellScreen> {
  int _currentIndex = 0;

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(currentUserProvider).value;
    final tr = ref.watch(translationsProvider);
    final isGuard = user?.isGuard == true;
    final isResident = user?.isResident == true;

    // Define tabs per role
    final List<Widget> pages = [];
    final List<BottomNavigationBarItem> navItems = [];

    if (isGuard) {
      pages.addAll([
        const HomeTab(),
        const EntryTab(),
        const LogbookTab(),
        const LockersTab(),
        const VendorsTab(),
      ]);
      navItems.addAll([
        BottomNavigationBarItem(
          icon: const Icon(Icons.dashboard_outlined),
          activeIcon: const Icon(Icons.dashboard_rounded),
          label: tr.overview,
        ),
        BottomNavigationBarItem(
          icon: const Icon(Icons.door_front_door_outlined),
          activeIcon: const Icon(Icons.door_front_door_rounded),
          label: tr.entry,
        ),
        BottomNavigationBarItem(
          icon: const Icon(Icons.history_rounded),
          activeIcon: const Icon(Icons.history_rounded),
          label: tr.logbook,
        ),
        BottomNavigationBarItem(
          icon: const Icon(Icons.all_inbox_outlined),
          activeIcon: const Icon(Icons.all_inbox_rounded),
          label: tr.lockers,
        ),
        BottomNavigationBarItem(
          icon: const Icon(Icons.storefront_outlined),
          activeIcon: const Icon(Icons.storefront_rounded),
          label: tr.vendors,
        ),
      ]);
    } else if (isResident) {
      pages.addAll([
        const HomeTab(),
        const PreRegTab(),
        const LogbookTab(),
        const VendorsTab(),
      ]);
      navItems.addAll([
        BottomNavigationBarItem(
          icon: const Icon(Icons.dashboard_outlined),
          activeIcon: const Icon(Icons.dashboard_rounded),
          label: tr.overview,
        ),
        BottomNavigationBarItem(
          icon: const Icon(Icons.qr_code_rounded),
          activeIcon: const Icon(Icons.qr_code_2_rounded),
          label: tr.preRegister,
        ),
        BottomNavigationBarItem(
          icon: const Icon(Icons.history_rounded),
          activeIcon: const Icon(Icons.history_rounded),
          label: tr.logbook,
        ),
        BottomNavigationBarItem(
          icon: const Icon(Icons.storefront_outlined),
          activeIcon: const Icon(Icons.storefront_rounded),
          label: tr.vendors,
        ),
      ]);
    } else {
      // Admin
      pages.addAll([
        const HomeTab(),
        const LogbookTab(),
        const LockersTab(),
        const AnalyticsTab(),
        const VendorsTab(),
      ]);
      navItems.addAll([
        BottomNavigationBarItem(
          icon: const Icon(Icons.dashboard_outlined),
          activeIcon: const Icon(Icons.dashboard_rounded),
          label: tr.overview,
        ),
        BottomNavigationBarItem(
          icon: const Icon(Icons.history_rounded),
          activeIcon: const Icon(Icons.history_rounded),
          label: tr.logbook,
        ),
        BottomNavigationBarItem(
          icon: const Icon(Icons.all_inbox_outlined),
          activeIcon: const Icon(Icons.all_inbox_rounded),
          label: tr.lockers,
        ),
        BottomNavigationBarItem(
          icon: const Icon(Icons.insights_rounded),
          activeIcon: const Icon(Icons.insights_rounded),
          label: tr.analytics,
        ),
        BottomNavigationBarItem(
          icon: const Icon(Icons.storefront_outlined),
          activeIcon: const Icon(Icons.storefront_rounded),
          label: tr.vendors,
        ),
      ]);
    }

    final safeIndex = _currentIndex < pages.length ? _currentIndex : 0;

    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(8),
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFF00E5FF).withValues(alpha: 0.35),
                    blurRadius: 8,
                    spreadRadius: 1,
                  ),
                ],
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: Image.asset(
                  'assets/icon/app_logo.png',
                  width: 30,
                  height: 30,
                  fit: BoxFit.contain,
                ),
              ),
            ),
            const SizedBox(width: 10),
            Text(
              user?.society ?? 'Secure Gate',
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                fontFamily: 'Poppins',
              ),
            ),
          ],
        ),
        actions: [
          Consumer(
            builder: (context, ref, child) {
              final alertsState = ref.watch(alertsManagerProvider);
              final unread = alertsState.totalUnreadCount;

              return IconButton(
                icon: Badge(
                  isLabelVisible: unread > 0,
                  label: Text(
                    unread > 99 ? '99+' : unread.toString(),
                    style: const TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                  backgroundColor: AppColors.error,
                  child: Icon(
                    unread > 0
                        ? Icons.notifications_active_rounded
                        : Icons.notifications_none_rounded,
                    color: unread > 0 ? AppColors.error : null,
                  ),
                ),
                tooltip: 'Alerts',
                onPressed: () => context.push('/alerts'),
              );
            },
          ),
          IconButton(
            icon: const Icon(Icons.settings_outlined),
            tooltip: 'Settings',
            onPressed: () => context.push('/settings'),
          ),
        ],
      ),
      body: pages[safeIndex],
      floatingActionButton: HoldSosButton(
        onTrigger: () => showEmergencySheet(context),
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.endFloat,
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: safeIndex,
        onTap: (index) => setState(() => _currentIndex = index),
        type: BottomNavigationBarType.fixed,
        selectedItemColor: isGuard
            ? AppColors.guardPrimary
            : (isResident
                ? AppColors.residentPrimary
                : AppColors.adminPrimary),
        unselectedItemColor: AppColors.textDarkSecondary,
        items: navItems,
      ),
    );
  }
}
