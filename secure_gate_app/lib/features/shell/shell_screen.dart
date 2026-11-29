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

class ShellTabNotifier extends Notifier<int> {
  @override
  int build() => 0;
  void setTab(int index) => state = index;
}

final shellTabProvider =
    NotifierProvider.autoDispose<ShellTabNotifier, int>(ShellTabNotifier.new);

class ShellScreen extends ConsumerStatefulWidget {
  const ShellScreen({super.key});

  @override
  ConsumerState<ShellScreen> createState() => _ShellScreenState();
}

class _ShellScreenState extends ConsumerState<ShellScreen> {
  @override
  Widget build(BuildContext context) {
    final user = ref.watch(currentUserProvider).value;
    final tr = ref.watch(translationsProvider);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isGuard = user?.isGuard == true;
    final isResident = user?.isResident == true;
    final currentIndex = ref.watch(shellTabProvider);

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
      pages.addAll([
        const HomeTab(),
        const AnalyticsTab(),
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
          icon: const Icon(Icons.analytics_outlined),
          activeIcon: const Icon(Icons.analytics_rounded),
          label: tr.analytics,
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
    }

    final safeIndex = currentIndex.clamp(0, pages.length - 1);

    return Scaffold(
      extendBodyBehindAppBar: false,
      appBar: PreferredSize(
        preferredSize: const Size.fromHeight(64),
        child: Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: isDark
                  ? [
                      const Color(0xFF0F3932).withValues(alpha: 0.8),
                      Colors.transparent,
                    ]
                  : [
                      const Color(0xFFB5EADF).withValues(alpha: 0.7),
                      Colors.transparent,
                    ],
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
            ),
          ),
          child: AppBar(
            backgroundColor: Colors.transparent,
            elevation: 0,
            titleSpacing: 10,
            title: Row(
              children: [
                // App Logo (hidden in resident login on logbook tab)
                if (!(isResident && safeIndex == 2)) ...[
                  Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: isDark ? const Color(0xFF0D2522) : Colors.white,
                      borderRadius: BorderRadius.circular(10),
                      boxShadow: [
                        BoxShadow(
                          color: const Color(0xFF00E5BE).withValues(alpha: 0.25),
                          blurRadius: 8,
                          spreadRadius: 1,
                        ),
                      ],
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(10),
                      child: Image.asset(
                        'assets/icon/app_logo.png',
                        width: 32,
                        height: 32,
                        fit: BoxFit.contain,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                ],
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        user?.society ?? 'Green Valley',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          fontFamily: 'Poppins',
                          color: isDark ? AppColors.textDarkPrimary : AppColors.textLightPrimary,
                        ),
                      ),
                      Text(
                        'Secure Gate',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 11,
                          color: isDark ? AppColors.textDarkSecondary : AppColors.textLightSecondary,
                          fontFamily: 'Poppins',
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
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
                        color: unread > 0
                            ? AppColors.error
                            : (isDark ? AppColors.textDarkPrimary : AppColors.textLightPrimary),
                      ),
                    ),
                    tooltip: 'Alerts',
                    onPressed: () => context.push('/alerts'),
                  );
                },
              ),
              IconButton(
                icon: Icon(
                  Icons.settings_outlined,
                  color: isDark ? AppColors.textDarkPrimary : AppColors.textLightPrimary,
                ),
                tooltip: 'Settings',
                onPressed: () => context.push('/settings'),
              ),
            ],
          ),
        ),
      ),
      body: pages[safeIndex],
      floatingActionButton: HoldSosButton(
        onTrigger: () => showEmergencySheet(context),
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.endFloat,
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: isDark ? const Color(0xFF071B17) : Colors.white,
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: isDark ? 0.4 : 0.06),
              blurRadius: 16,
              offset: const Offset(0, -2),
            ),
          ],
        ),
        child: BottomNavigationBar(
          currentIndex: safeIndex,
          onTap: (index) => ref.read(shellTabProvider.notifier).setTab(index),
          type: BottomNavigationBarType.fixed,
          backgroundColor: Colors.transparent,
          elevation: 0,
          selectedItemColor: const Color(0xFF00E5BE),
          unselectedItemColor: isDark ? const Color(0xFF5B7873) : const Color(0xFF88A4A0),
          items: navItems,
        ),
      ),
    );
  }
}
