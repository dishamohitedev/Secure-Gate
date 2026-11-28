import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/localization/app_translations.dart';
import '../../core/theme/tokens.dart';
import '../../core/utils/formatters.dart';
import '../../data/models/user.dart';
import '../../data/models/visitor.dart';
import '../../data/models/walkin_request.dart';
import '../../data/models/stats.dart';
import '../../data/models/locker.dart';
import '../../data/repositories/providers.dart';
import '../../shared/widgets/stat_card.dart';
import '../../shared/widgets/glass_card.dart';
import '../../shared/widgets/status_badge.dart';
import '../../shared/widgets/section_header.dart';
import '../../shared/widgets/empty_state.dart';
import '../../core/notifications/alerts_manager.dart';
import '../../core/notifications/notification_service.dart';
import '../logbook/logbook_tab.dart' show logbookVisitorsProvider, logbookFilterProvider;
import '../shell/shell_screen.dart' show shellTabProvider;
import '../vendors/rate_duty_dialog.dart';

// Home state providers
final homeStatsProvider = FutureProvider<SocietyStats>((ref) async {
  final repo = ref.watch(analyticsRepositoryProvider);
  final res = await repo.getAnalytics();
  return res['stats'] as SocietyStats;
});

final homeWalkinQueueProvider =
    FutureProvider<List<WalkinRequest>>((ref) async {
  final repo = ref.watch(visitorRepositoryProvider);
  return repo.getWalkinQueue();
});

final homeRecentVisitorsProvider = FutureProvider<List<Visitor>>((ref) async {
  final repo = ref.watch(visitorRepositoryProvider);
  return repo.getVisitors();
});

final homeLockersProvider = FutureProvider<List<Locker>>((ref) async {
  final repo = ref.watch(lockerRepositoryProvider);
  return repo.getLockers();
});

class HomeTab extends ConsumerWidget {
  const HomeTab({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(currentUserProvider).value;
    final statsAsync = ref.watch(homeStatsProvider);

    return RefreshIndicator(
      onRefresh: () async {
        ref.invalidate(homeStatsProvider);
        ref.invalidate(homeWalkinQueueProvider);
        ref.invalidate(homeRecentVisitorsProvider);
        ref.invalidate(homeLockersProvider);
      },
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Welcome Guard Profile Card
            _UserHeader(user: user),
            const SizedBox(height: 16),

            // KPI Stats Grid (2x2)
            statsAsync.when(
              data: (stats) => _StatsGrid(stats: stats, role: user?.role ?? ''),
              loading: () => const Center(
                child: Padding(
                  padding: EdgeInsets.all(24),
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
              ),
              error: (_, _) => const SizedBox.shrink(),
            ),
            const SizedBox(height: 12),

            // Active Security Alerts Banner (shows missing parcels & critical security alerts on Overview for all users)
            const _ActiveAlertsBanner(),
            const SizedBox(height: 4),

            // Role specific contents
            if (user?.isResident == true) ...[
              _ResidentApprovalsSection(),
              const SizedBox(height: 16),
              _ResidentDeliveriesSection(flat: user?.flat ?? ''),
              const SizedBox(height: 16),
              _RecentEntriesSection(),
            ] else if (user?.isGuard == true) ...[
              _GuardQuickActions(),
              const SizedBox(height: 10),
              _RecentEntriesSection(),
            ] else if (user?.isAdmin == true) ...[
              _AdminOverviewSection(),
              const SizedBox(height: 10),
              _RecentEntriesSection(),
            ],
            const SizedBox(height: 80),
          ],
        ),
      ),
    );
  }
}

class _ActiveAlertsBanner extends ConsumerWidget {
  const _ActiveAlertsBanner();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final alertsState = ref.watch(alertsManagerProvider);
    final activeAlerts = alertsState.anomalies
        .where((a) => a.type == 'PARCEL_MISSING' || a.isCritical)
        .toList();
    if (activeAlerts.isEmpty) return const SizedBox.shrink();

    return Column(
      children: activeAlerts.map((alert) {
        final isParcel = alert.type == 'PARCEL_MISSING';
        return Container(
          margin: const EdgeInsets.only(bottom: 12),
          decoration: BoxDecoration(
            color: AppColors.error.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: AppColors.error.withValues(alpha: 0.7),
              width: 1.5,
            ),
          ),
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: () => context.push('/alerts'),
              borderRadius: BorderRadius.circular(14),
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: AppColors.error.withValues(alpha: 0.2),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        isParcel
                            ? Icons.inventory_2_rounded
                            : Icons.warning_amber_rounded,
                        color: AppColors.error,
                        size: 22,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Text(
                                isParcel
                                    ? 'PARCEL MISSING ALERT'
                                    : alert.type.replaceAll('_', ' '),
                                style: const TextStyle(
                                  color: AppColors.error,
                                  fontSize: 13,
                                  fontWeight: FontWeight.bold,
                                  letterSpacing: 0.4,
                                ),
                              ),
                              const Spacer(),
                              const Icon(Icons.arrow_forward_ios_rounded,
                                  color: AppColors.error, size: 12),
                            ],
                          ),
                          const SizedBox(height: 3),
                          Text(
                            alert.message,
                            style: const TextStyle(
                              fontSize: 12,
                              color: AppColors.textDarkPrimary,
                              fontWeight: FontWeight.w500,
                            ),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      }).toList(),
    );
  }
}

class _UserHeader extends StatelessWidget {
  final User? user;

  const _UserHeader({required this.user});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      decoration: BoxDecoration(
        color: isDark ? AppColors.darkCard : AppColors.lightSurface,
        borderRadius: BorderRadius.circular(AppRadii.lg),
        border: Border.all(
          color: isDark ? AppColors.darkBorder : AppColors.lightBorder,
          width: 1,
        ),
        boxShadow: [
          BoxShadow(
            color: isDark
                ? Colors.black.withValues(alpha: 0.3)
                : const Color(0xFF00E5BE).withValues(alpha: 0.05),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        children: [
          // Teal wave accent at bottom right of profile card (as seen in mockup)
          Positioned(
            right: -15,
            bottom: -25,
            child: Container(
              width: 130,
              height: 50,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(40),
                gradient: LinearGradient(
                  colors: [
                    const Color(0xFF00E5BE).withValues(alpha: isDark ? 0.35 : 0.4),
                    const Color(0xFF0D9488).withValues(alpha: isDark ? 0.1 : 0.15),
                  ],
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            child: Row(
              children: [
                CircleAvatar(
                  radius: 24,
                  backgroundColor: isDark
                      ? const Color(0xFF0A2B25)
                      : const Color(0xFFD6F6EE),
                  child: Text(
                    (user?.name.isNotEmpty == true ? user!.name[0] : 'R')
                        .toUpperCase(),
                    style: const TextStyle(
                      color: Color(0xFF00E5BE),
                      fontWeight: FontWeight.w700,
                      fontSize: 18,
                      fontFamily: 'Poppins',
                    ),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        user?.name ?? 'Ravi Kumar',
                        style: TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w700,
                          fontFamily: 'Poppins',
                          color: isDark
                              ? AppColors.textDarkPrimary
                              : AppColors.textLightPrimary,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        user?.isResident == true
                            ? 'Flat ${user?.flat} • ${user?.society}'
                            : '${(user?.role ?? 'GUARD').toUpperCase()} • ${user?.society ?? 'Green Valley'}',
                        style: TextStyle(
                          fontSize: 12,
                          color: isDark
                              ? AppColors.textDarkSecondary
                              : AppColors.textLightSecondary,
                          fontFamily: 'Poppins',
                        ),
                      ),
                    ],
                  ),
                ),
                // Pill badge for role
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                  decoration: BoxDecoration(
                    color: const Color(0xFF00E5BE).withValues(alpha: isDark ? 0.3 : 0.2),
                    borderRadius: BorderRadius.circular(AppRadii.pill),
                  ),
                  child: Text(
                    (user?.role ?? 'GUARD').toUpperCase(),
                    style: const TextStyle(
                      color: Color(0xFF00E5BE),
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      fontFamily: 'Poppins',
                      letterSpacing: 0.5,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _StatsGrid extends ConsumerWidget {
  final SocietyStats stats;
  final String role;

  const _StatsGrid({required this.stats, required this.role});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tr = ref.watch(translationsProvider);

    return GridView.count(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      crossAxisCount: 2,
      crossAxisSpacing: 12,
      mainAxisSpacing: 12,
      childAspectRatio: 1.32,
      children: [
        // 1. Active Visitors (Hero Card with wave background)
        StatCard(
          title: tr.statActive,
          value: '${stats.activeCount}',
          icon: Icons.people_outline_rounded,
          hasWaveBg: true,
          onTap: () {
            ref.read(logbookFilterProvider.notifier).set('active');
            ref.read(shellTabProvider.notifier).setTab(2);
          },
        ),
        // 2. Today's Entries (with arrow indicator icon)
        StatCard(
          title: tr.statToday,
          value: '${stats.todayCount}',
          icon: Icons.badge_outlined,
          accentColor: const Color(0xFF00E5BE),
          trailingIcon: const Icon(
            Icons.arrow_forward_rounded,
            color: Color(0xFF00E5BE),
            size: 20,
          ),
          onTap: () {
            ref.read(logbookFilterProvider.notifier).set('all');
            ref.read(shellTabProvider.notifier).setTab(2);
          },
        ),
        // 3. Total Logs (with document / checklist icon)
        StatCard(
          title: tr.statTotal,
          value: '${stats.totalCount}',
          icon: Icons.history_rounded,
          accentColor: const Color(0xFF00E5BE),
          trailingIcon: Icon(
            Icons.article_outlined,
            color: const Color(0xFF00E5BE).withValues(alpha: 0.6),
            size: 20,
          ),
          onTap: () {
            ref.read(logbookFilterProvider.notifier).set('all');
            ref.read(shellTabProvider.notifier).setTab(2);
          },
        ),
        // 4. Security Alerts (with shield checkmark icon)
        StatCard(
          title: tr.statAlerts,
          value: '${stats.alertCount}',
          icon: Icons.notifications_none_rounded,
          accentColor: const Color(0xFF00E5BE),
          trailingIcon: Icon(
            Icons.verified_user_rounded,
            color: const Color(0xFF00E5BE).withValues(alpha: 0.8),
            size: 22,
          ),
          onTap: () => context.push('/alerts'),
        ),
      ],
    );
  }
}

class _ResidentApprovalsSection extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.listen(alertsManagerProvider, (_, __) {
      ref.invalidate(homeWalkinQueueProvider);
    });
    final queueAsync = ref.watch(homeWalkinQueueProvider);
    final tr = ref.watch(translationsProvider);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SectionHeader(
          title: tr.gateApprovals,
          actionLabel: tr.refresh,
          onAction: () => ref.invalidate(homeWalkinQueueProvider),
        ),
        queueAsync.when(
          data: (requests) {
            final pending = requests.where((r) => r.isWaiting).toList();
            if (pending.isEmpty) {
              return GlassCard(
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  child: Center(
                    child: Text(
                      tr.noPendingRequests,
                      style: const TextStyle(fontSize: 13, color: AppColors.textDarkSecondary),
                    ),
                  ),
                ),
              );
            }
            return Column(
              children: pending.map((req) {
                return GlassCard(
                  margin: const EdgeInsets.only(bottom: 10),
                  borderColor: AppColors.warning.withValues(alpha: 0.5),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Text(
                              req.name,
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w600,
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          const SizedBox(width: 8),
                          const StatusBadge(status: 'WAITING'),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Phone: ${req.phone} • ${req.purpose}',
                        style: const TextStyle(
                          fontSize: 13,
                          color: AppColors.textDarkSecondary,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton(
                              onPressed: () async {
                                final repo = ref.read(visitorRepositoryProvider);
                                await repo.decideWalkin(req.id, 'denied');
                                ref.invalidate(homeWalkinQueueProvider);
                              },
                              style: OutlinedButton.styleFrom(
                                foregroundColor: AppColors.error,
                                side: const BorderSide(color: AppColors.error),
                              ),
                              child: const Text('Deny'),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: ElevatedButton(
                              onPressed: () async {
                                final repo = ref.read(visitorRepositoryProvider);
                                await repo.decideWalkin(req.id, 'approved');
                                ref.invalidate(homeWalkinQueueProvider);
                              },
                              style: ElevatedButton.styleFrom(
                                backgroundColor: const Color(0xFF00E5BE),
                                foregroundColor: Colors.black,
                              ),
                              child: const Text('Approve'),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                );
              }).toList(),
            );
          },
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (e, _) => Text('Error: $e'),
        ),
      ],
    );
  }
}

class _ResidentDeliveriesSection extends ConsumerWidget {
  final String flat;

  const _ResidentDeliveriesSection({required this.flat});

  void _confirmParcelMissing(
      BuildContext context, WidgetRef ref, int lockerId, String flat) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Row(
          children: [
            Icon(Icons.report_problem_rounded, color: AppColors.error),
            SizedBox(width: 8),
            Expanded(
              child: Text(
                'Report Missing Parcel',
                style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
              ),
            ),
          ],
        ),
        content: Text(
          'Are you sure the parcel is missing from Locker #$lockerId?\n\n'
          'This will report a security alert to all guards, administrators, and residents across the entire society immediately.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(ctx);
              final lockerRepo = ref.read(lockerRepositoryProvider);

              try {
                // Report missing parcel & release locker
                await lockerRepo.reportMissingParcel(lockerId, flat);

                // Immediate notification on the reporting phone
                await NotificationService().showNotification(
                  id: ('parcel_missing_$lockerId').hashCode,
                  title: '🚨 PARCEL MISSING: Locker #$lockerId',
                  body:
                      'Parcel reported missing from Smart Locker #$lockerId (Flat $flat). Broadcasted to guards and residents.',
                );

                // Refresh providers
                ref.invalidate(homeLockersProvider);
                ref.invalidate(homeStatsProvider);
                await ref
                    .read(alertsManagerProvider.notifier)
                    .fetchAlerts();

                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text(
                          'Missing parcel alert broadcasted to society!'),
                      backgroundColor: AppColors.error,
                    ),
                  );
                }
              } catch (e) {
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('Error: $e'),
                      backgroundColor: AppColors.error,
                    ),
                  );
                }
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.error,
              foregroundColor: Colors.white,
            ),
            child: const Text('Report Missing'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final lockersAsync = ref.watch(homeLockersProvider);
    final tr = ref.watch(translationsProvider);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SectionHeader(title: tr.smartLockers),
        lockersAsync.when(
          data: (lockers) {
            final myLockers = lockers
                .where((l) =>
                    l.isOccupied &&
                    (l.resident?.toUpperCase() == flat.toUpperCase()))
                .toList();

            if (myLockers.isEmpty) {
              return GlassCard(
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  child: Center(
                    child: Text(
                      tr.noPackages,
                      style: const TextStyle(
                          fontSize: 13, color: AppColors.textDarkSecondary),
                    ),
                  ),
                ),
              );
            }

            return Column(
              children: myLockers.map((locker) {
                return GlassCard(
                  margin: const EdgeInsets.only(bottom: 10),
                  borderColor:
                      const Color(0xFF00E5BE).withValues(alpha: 0.5),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: const Color(0xFF00E5BE)
                                  .withValues(alpha: 0.15),
                              borderRadius:
                                  BorderRadius.circular(AppRadii.sm),
                            ),
                            child: const Icon(
                              Icons.inventory_2_outlined,
                              color: Color(0xFF00E5BE),
                              size: 22,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Smart Locker #${locker.id}',
                                  style: const TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                const Text(
                                  'Package deposited · Ready for pickup',
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: AppColors.textDarkSecondary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      Row(
                        children: [
                          Expanded(
                            child: ElevatedButton.icon(
                              onPressed: () async {
                                final repo =
                                    ref.read(lockerRepositoryProvider);
                                await repo.releaseLocker(locker.id);
                                ref.invalidate(homeLockersProvider);
                                if (context.mounted) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content: Text(
                                          'Package collected from Locker #${locker.id}!'),
                                      backgroundColor: AppColors.success,
                                    ),
                                  );
                                }
                              },
                              icon: const Icon(Icons.check_circle_outline,
                                  size: 15),
                              label: const Text("I've Collected It",
                                  style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600)),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: const Color(0xFF00E5BE),
                                foregroundColor: Colors.black,
                                padding:
                                    const EdgeInsets.symmetric(vertical: 10),
                                elevation: 0,
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: OutlinedButton.icon(
                              onPressed: () => _confirmParcelMissing(
                                  context, ref, locker.id, flat),
                              icon: const Icon(Icons.warning_amber_rounded,
                                  size: 15),
                              label: const Text('Parcel Missing',
                                  style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600)),
                              style: OutlinedButton.styleFrom(
                                foregroundColor: AppColors.error,
                                side:
                                    const BorderSide(color: AppColors.error),
                                padding:
                                    const EdgeInsets.symmetric(vertical: 10),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                );
              }).toList(),
            );
          },
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (e, _) => Text('Error: $e'),
        ),
      ],
    );
  }
}

class _GuardQuickActions extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SectionHeader(title: 'Gate Operations'),
        Row(
          children: [
            // Left Button: Scan Pass (Glowing emerald/teal gradient button)
            Expanded(
              child: InkWell(
                onTap: () => context.push('/qr-scan'),
                borderRadius: BorderRadius.circular(AppRadii.lg),
                child: Container(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: isDark
                          ? [const Color(0xFF00E5BE), const Color(0xFF059669)]
                          : [const Color(0xFF00E5BE), const Color(0xFF0D9488)],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(AppRadii.lg),
                    boxShadow: [
                      BoxShadow(
                        color: const Color(0xFF00E5BE).withValues(alpha: 0.3),
                        blurRadius: 10,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Column(
                    children: [
                      Icon(
                        Icons.qr_code_scanner_rounded,
                        color: isDark ? Colors.black : Colors.white,
                        size: 26,
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Scan Pass',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: isDark ? Colors.black : Colors.white,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(width: 12),
            // Right Button: AI Anomaly Alerts (Glass card with teal shield icon)
            Expanded(
              child: GlassCard(
                onTap: () => context.push('/alerts'),
                padding: const EdgeInsets.symmetric(vertical: 16),
                child: const Column(
                  children: [
                    Icon(
                      Icons.shield_outlined,
                      color: Color(0xFF00E5BE),
                      size: 26,
                    ),
                    SizedBox(height: 6),
                    Text(
                      'AI Anomaly Alerts',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _AdminOverviewSection extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SectionHeader(title: 'Admin Shortcuts'),
        Row(
          children: [
            Expanded(
              child: GlassCard(
                onTap: () => context.push('/blacklist'),
                padding: const EdgeInsets.symmetric(vertical: 14),
                child: const Column(
                  children: [
                    Icon(Icons.block_rounded,
                        color: AppColors.error, size: 26),
                    SizedBox(height: 6),
                    Text(
                      'Blacklist',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: GlassCard(
                onTap: () => context.push('/alerts'),
                padding: const EdgeInsets.symmetric(vertical: 14),
                child: const Column(
                  children: [
                    Icon(Icons.emergency_rounded,
                        color: AppColors.warning, size: 26),
                    SizedBox(height: 6),
                    Text(
                      'Emergencies',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _RecentEntriesSection extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final visitorsAsync = ref.watch(homeRecentVisitorsProvider);
    final user = ref.watch(currentUserProvider).value;
    final tr = ref.watch(translationsProvider);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SectionHeader(
          title: tr.recentActivity,
          actionLabel: tr.refresh,
          onAction: () => ref.invalidate(homeRecentVisitorsProvider),
        ),
        visitorsAsync.when(
          data: (visitors) {
            final recents = visitors.take(5).toList();
            if (recents.isEmpty) {
              return const EmptyState(
                icon: Icons.history_rounded,
                title: 'No Visitor Logs',
                message: 'No gate visitor records found for today.',
              );
            }
            return Column(
              children: recents.map((v) {
                final effectiveStatus = v.hasExited
                    ? 'exited'
                    : v.hasLeftFlat
                        ? 'left_flat'
                        : v.status;

                return GlassCard(
                  margin: const EdgeInsets.only(bottom: 8),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                  child: Row(
                    children: [
                      // Flat pill badge with cyan border
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 9, vertical: 4),
                        decoration: BoxDecoration(
                          color: const Color(0xFF00E5BE)
                              .withValues(alpha: isDark ? 0.12 : 0.1),
                          borderRadius: BorderRadius.circular(AppRadii.pill),
                          border: Border.all(
                            color:
                                const Color(0xFF00E5BE).withValues(alpha: 0.4),
                            width: 1,
                          ),
                        ),
                        child: Text(
                          v.flat,
                          style: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFF00E5BE),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              v.name,
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                                color: isDark
                                    ? AppColors.textDarkPrimary
                                    : AppColors.textLightPrimary,
                              ),
                            ),
                            const SizedBox(height: 1),
                            Text(
                              v.hasLeftFlat && !v.hasExited
                                  ? '${v.purpose} • Departing (Left Flat)'
                                  : '${v.purpose} • ${Formatters.relativeTime(v.entryTime)}',
                              style: TextStyle(
                                fontSize: 12,
                                color: v.hasLeftFlat && !v.hasExited
                                    ? AppColors.warning
                                    : (isDark
                                        ? AppColors.textDarkSecondary
                                        : AppColors.textLightSecondary),
                                fontWeight: v.hasLeftFlat && !v.hasExited
                                    ? FontWeight.w600
                                    : FontWeight.normal,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),

                      // Action button or status badge
                      if (v.isActive &&
                          user?.isResident == true &&
                          !v.hasLeftFlat)
                        ElevatedButton.icon(
                          onPressed: () async {
                            final repo = ref.read(visitorRepositoryProvider);
                            await repo.markLeftFlat(v.id);
                            ref.invalidate(homeRecentVisitorsProvider);
                            ref.invalidate(homeStatsProvider);
                            ref.invalidate(logbookVisitorsProvider);
                            if (context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content:
                                      Text('${v.name} marked as left flat!'),
                                  backgroundColor: AppColors.success,
                                ),
                              );
                              if (v.isVendor) {
                                await showRateDutyDialog(context, ref, v);
                              }
                            }
                          },
                          icon: const Icon(Icons.directions_walk_rounded,
                              size: 14),
                          label: const Text('Left Flat',
                              style: TextStyle(
                                  fontSize: 11, fontWeight: FontWeight.w700)),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.warning,
                            foregroundColor: Colors.black,
                            padding: const EdgeInsets.symmetric(
                                horizontal: 10, vertical: 0),
                            minimumSize: const Size(0, 32),
                            elevation: 0,
                          ),
                        )
                      else if (v.isActive &&
                          (user?.isGuard == true || user?.isAdmin == true))
                        ElevatedButton.icon(
                          onPressed: () async {
                            final repo = ref.read(visitorRepositoryProvider);
                            await repo.confirmExit(v.id);
                            ref.invalidate(homeRecentVisitorsProvider);
                            ref.invalidate(homeStatsProvider);
                            ref.invalidate(logbookVisitorsProvider);
                            if (context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(
                                      'Gate exit confirmed for ${v.name}!'),
                                  backgroundColor: AppColors.success,
                                ),
                              );
                            }
                          },
                          icon: const Icon(Icons.logout_rounded, size: 14),
                          label: const Text('Confirm Exit',
                              style: TextStyle(
                                  fontSize: 11, fontWeight: FontWeight.w700)),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: v.hasLeftFlat
                                ? const Color(0xFF00E5BE)
                                : AppColors.guardPrimary,
                            foregroundColor:
                                v.hasLeftFlat ? Colors.black : Colors.white,
                            padding: const EdgeInsets.symmetric(
                                horizontal: 10, vertical: 0),
                            minimumSize: const Size(0, 32),
                            elevation: 0,
                          ),
                        )
                      else if (user?.isResident == true && v.hasLeftFlat && v.isVendor)
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            StatusBadge(status: effectiveStatus),
                            const SizedBox(width: 6),
                            if (v.isRated)
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 6, vertical: 2),
                                decoration: BoxDecoration(
                                  color:
                                      AppColors.warning.withValues(alpha: 0.2),
                                  borderRadius: BorderRadius.circular(4),
                                ),
                                child: Text(
                                  '${v.rating}★',
                                  style: const TextStyle(
                                    color: AppColors.warning,
                                    fontWeight: FontWeight.bold,
                                    fontSize: 12,
                                  ),
                                ),
                              )
                            else
                              IconButton(
                                constraints: const BoxConstraints(),
                                padding: const EdgeInsets.all(4),
                                icon: const Icon(Icons.star_rounded,
                                    color: AppColors.warning, size: 22),
                                tooltip: 'Rate Service',
                                onPressed: () =>
                                    showRateDutyDialog(context, ref, v),
                              ),
                          ],
                        )
                      else
                        StatusBadge(status: effectiveStatus),
                    ],
                  ),
                );
              }).toList(),
            );
          },
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (e, _) => Text('Error: $e'),
        ),
      ],
    );
  }
}
