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
            // Welcome Header
            _UserHeader(user: user),
            const SizedBox(height: 16),

            // KPI Stats Grid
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
            const SizedBox(height: 20),

            // Role specific contents
            if (user?.isResident == true) ...[
              _ResidentApprovalsSection(),
              const SizedBox(height: 16),
              _ResidentDeliveriesSection(flat: user?.flat ?? ''),
            ] else if (user?.isGuard == true) ...[
              _GuardQuickActions(),
              const SizedBox(height: 16),
              _RecentEntriesSection(),
            ] else if (user?.isAdmin == true) ...[
              _AdminOverviewSection(),
              const SizedBox(height: 16),
              _RecentEntriesSection(),
            ],
            const SizedBox(height: 32),
          ],
        ),
      ),
    );
  }
}

class _UserHeader extends StatelessWidget {
  final User? user;

  const _UserHeader({required this.user});

  @override
  Widget build(BuildContext context) {
    final roleColor = user?.isGuard == true
        ? AppColors.guardPrimary
        : (user?.isResident == true
            ? AppColors.residentPrimary
            : AppColors.adminPrimary);

    return GlassCard(
      padding: const EdgeInsets.all(16),
      child: Row(
        children: [
          CircleAvatar(
            radius: 24,
            backgroundColor: roleColor.withValues(alpha: 0.15),
            child: Text(
              (user?.name.isNotEmpty == true ? user!.name[0] : 'U')
                  .toUpperCase(),
              style: TextStyle(
                color: roleColor,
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
                  user?.name ?? 'Welcome Back',
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                    fontFamily: 'Poppins',
                  ),
                ),
                Text(
                  user?.isResident == true
                      ? 'Flat ${user?.flat} • ${user?.society}'
                      : '${user?.role.toUpperCase()} • ${user?.society}',
                  style: TextStyle(
                    fontSize: 12,
                    color: Theme.of(context).brightness == Brightness.dark
                        ? AppColors.textDarkSecondary
                        : AppColors.textLightSecondary,
                    fontFamily: 'Poppins',
                  ),
                ),
              ],
            ),
          ),
          StatusBadge(status: user?.role ?? 'User'),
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
      childAspectRatio: 1.6,
      children: [
        StatCard(
          title: tr.statActive,
          value: '${stats.activeCount}',
          icon: Icons.people_outline_rounded,
          accentColor: AppColors.success,
        ),
        StatCard(
          title: tr.statToday,
          value: '${stats.todayCount}',
          icon: Icons.badge_outlined,
          accentColor: AppColors.primary,
        ),
        StatCard(
          title: tr.statTotal,
          value: '${stats.totalCount}',
          icon: Icons.history_rounded,
          accentColor: AppColors.secondary,
        ),
        StatCard(
          title: tr.statAlerts,
          value: '${stats.alertCount}',
          icon: Icons.notifications_active_outlined,
          accentColor:
              stats.alertCount > 0 ? AppColors.error : AppColors.success,
          onTap: () => context.push('/alerts'),
        ),
      ],
    );
  }
}

class _ResidentApprovalsSection extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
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
                          Text(
                            req.name,
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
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
                                backgroundColor: AppColors.success,
                                foregroundColor: Colors.white,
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
                      style: const TextStyle(fontSize: 13, color: AppColors.textDarkSecondary),
                    ),
                  ),
                ),
              );
            }

            return Column(
              children: myLockers.map((locker) {
                return GlassCard(
                  margin: const EdgeInsets.only(bottom: 10),
                  borderColor: AppColors.primary.withValues(alpha: 0.5),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Locker #${locker.id}',
                            style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'Code: ${locker.code ?? '****'}',
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                              color: AppColors.primary,
                            ),
                          ),
                        ],
                      ),
                      ElevatedButton(
                        onPressed: () async {
                          final repo = ref.read(lockerRepositoryProvider);
                          await repo.releaseLocker(locker.id);
                          ref.invalidate(homeLockersProvider);
                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(content: Text('Locker released!')),
                            );
                          }
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.primary,
                          foregroundColor: Colors.white,
                        ),
                        child: const Text("I've Collected It"),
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
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SectionHeader(title: 'Gate Operations'),
        Row(
          children: [
            Expanded(
              child: GlassCard(
                onTap: () => context.push('/qr-scan'),
                padding: const EdgeInsets.symmetric(vertical: 14),
                child: const Column(
                  children: [
                    Icon(Icons.qr_code_scanner_rounded,
                        color: AppColors.guardPrimary, size: 28),
                    SizedBox(height: 6),
                    Text(
                      'Scan Pass',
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
                    Icon(Icons.shield_outlined,
                        color: AppColors.error, size: 28),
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
    final tr = ref.watch(translationsProvider);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SectionHeader(title: tr.recentActivity),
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
                return GlassCard(
                  margin: const EdgeInsets.only(bottom: 8),
                  child: Row(
                    children: [
                      CircleAvatar(
                        backgroundColor: AppColors.primary.withValues(alpha: 0.15),
                        child: Text(
                          v.flat,
                          style: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: AppColors.primary,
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
                              style: const TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            Text(
                              '${v.purpose} • ${Formatters.relativeTime(v.entryTime)}',
                              style: const TextStyle(
                                fontSize: 12,
                                color: AppColors.textDarkSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                      StatusBadge(status: v.status),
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
