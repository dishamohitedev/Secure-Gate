import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/theme/tokens.dart';
import '../../core/utils/formatters.dart';
import '../../data/models/visitor.dart';
import '../../data/repositories/providers.dart';
import '../../shared/widgets/glass_card.dart';
import '../../shared/widgets/status_badge.dart';
import '../../shared/widgets/empty_state.dart';
import '../home/home_tab.dart' show homeRecentVisitorsProvider;
import '../vendors/rate_duty_dialog.dart';

class LogbookSearchNotifier extends Notifier<String> {
  @override
  String build() => '';
  void set(String val) => state = val;
}

final logbookSearchProvider =
    NotifierProvider<LogbookSearchNotifier, String>(LogbookSearchNotifier.new);

class LogbookFilterNotifier extends Notifier<String> {
  @override
  String build() => 'all';
  void set(String val) => state = val;
}

final logbookFilterProvider =
    NotifierProvider<LogbookFilterNotifier, String>(LogbookFilterNotifier.new);

final logbookVisitorsProvider =
    FutureProvider.autoDispose<List<Visitor>>((ref) async {
  final repo = ref.watch(visitorRepositoryProvider);
  final search = ref.watch(logbookSearchProvider);
  return repo.getVisitors(search: search.isEmpty ? null : search);
});

class LogbookTab extends ConsumerWidget {
  const LogbookTab({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final visitorsAsync = ref.watch(logbookVisitorsProvider);
    final currentFilter = ref.watch(logbookFilterProvider);
    final user = ref.watch(currentUserProvider).value;

    return Column(
      children: [
        // Search & Filter header
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
          child: Column(
            children: [
              TextField(
                onChanged: (v) =>
                    ref.read(logbookSearchProvider.notifier).set(v),
                decoration: InputDecoration(
                  hintText: 'Search visitors by name, phone, flat...',
                  prefixIcon: const Icon(Icons.search_rounded),
                  suffixIcon: ref.watch(logbookSearchProvider).isNotEmpty
                      ? IconButton(
                          icon: const Icon(Icons.clear_rounded),
                          onPressed: () => ref
                              .read(logbookSearchProvider.notifier)
                              .set(''),
                        )
                      : null,
                ),
              ),
              const SizedBox(height: 10),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    _FilterChip(
                      label: 'All Visitors',
                      selected: currentFilter == 'all',
                      onSelected: () => ref
                          .read(logbookFilterProvider.notifier)
                          .set('all'),
                    ),
                    const SizedBox(width: 8),
                    _FilterChip(
                      label: 'Active Inside',
                      selected: currentFilter == 'active',
                      onSelected: () => ref
                          .read(logbookFilterProvider.notifier)
                          .set('active'),
                    ),
                    const SizedBox(width: 8),
                    _FilterChip(
                      label: 'Exited',
                      selected: currentFilter == 'exited',
                      onSelected: () => ref
                          .read(logbookFilterProvider.notifier)
                          .set('exited'),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),

        // List
        Expanded(
          child: RefreshIndicator(
            onRefresh: () async => ref.invalidate(logbookVisitorsProvider),
            child: visitorsAsync.when(
              data: (visitors) {
                var filtered = visitors;
                if (currentFilter == 'active') {
                  filtered = visitors.where((v) => v.isActive).toList();
                } else if (currentFilter == 'exited') {
                  filtered = visitors.where((v) => v.hasExited).toList();
                }

                if (filtered.isEmpty) {
                  return const EmptyState(
                    icon: Icons.search_off_rounded,
                    title: 'No Matching Logs',
                    message:
                        'No visitor records match your search or filter criteria.',
                  );
                }

                return ListView.builder(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 16, vertical: 8),
                  itemCount: filtered.length,
                  itemBuilder: (context, index) {
                    final v = filtered[index];
                    final effectiveStatus = v.hasExited
                        ? 'exited'
                        : v.hasLeftFlat
                            ? 'left_flat'
                            : v.status;

                    return GlassCard(
                      margin: const EdgeInsets.only(bottom: 10),
                      onTap: () => _showVisitorSheet(context, ref, v, user),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment:
                                MainAxisAlignment.spaceBetween,
                            children: [
                              Expanded(
                                child: Text(
                                  v.name,
                                  style: const TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w600,
                                  ),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              const SizedBox(width: 8),
                              StatusBadge(status: effectiveStatus),
                            ],
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Flat ${v.flat} • ${v.phone} • ${v.purpose}',
                            style: const TextStyle(
                              fontSize: 13,
                              color: AppColors.textDarkSecondary,
                            ),
                          ),
                          const Divider(height: 16),
                          Wrap(
                            spacing: 12,
                            runSpacing: 4,
                            alignment: WrapAlignment.spaceBetween,
                            children: [
                              Text(
                                'In: ${Formatters.formatTime(v.entryTime)}',
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: AppColors.success,
                                ),
                              ),
                              if (v.leftFlatTime != null)
                                Text(
                                  'Left Flat: ${Formatters.formatTime(v.leftFlatTime)}',
                                  style: const TextStyle(
                                    fontSize: 12,
                                    color: AppColors.warning,
                                  ),
                                ),
                              if (v.exitTime != null)
                                Text(
                                  'Out: ${Formatters.formatTime(v.exitTime)}',
                                  style: const TextStyle(
                                    fontSize: 12,
                                    color: AppColors.textDarkSecondary,
                                  ),
                                ),
                            ],
                          ),
                          if (v.isActive) ...[
                            const SizedBox(height: 12),
                            if (user?.isResident == true && !v.hasLeftFlat)
                              SizedBox(
                                width: double.infinity,
                                child: ElevatedButton.icon(
                                  onPressed: () async {
                                    final repo =
                                        ref.read(visitorRepositoryProvider);
                                    await repo.markLeftFlat(v.id);
                                    ref.invalidate(logbookVisitorsProvider);
                                    ref.invalidate(homeRecentVisitorsProvider);
                                    if (context.mounted) {
                                      ScaffoldMessenger.of(context)
                                          .showSnackBar(
                                        SnackBar(
                                          content: Text(
                                              '${v.name} marked as left flat!'),
                                          backgroundColor: AppColors.success,
                                        ),
                                      );
                                      if (v.isVendor) {
                                        await showRateDutyDialog(context, ref, v);
                                      }
                                    }
                                  },
                                  icon: const Icon(
                                      Icons.directions_walk_rounded,
                                      size: 16),
                                  label: const Text(
                                      'Mark Visitor Left My Flat'),
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: AppColors.warning,
                                    foregroundColor: Colors.black,
                                    padding: const EdgeInsets.symmetric(
                                        vertical: 10),
                                    elevation: 0,
                                  ),
                                ),
                              ),
                            if (user?.isResident == true && v.hasLeftFlat && v.isVendor) ...[
                              if (v.isRated)
                                Container(
                                  width: double.infinity,
                                  padding: const EdgeInsets.symmetric(vertical: 8),
                                  decoration: BoxDecoration(
                                    color: AppColors.success.withValues(alpha: 0.12),
                                    borderRadius: BorderRadius.circular(AppRadii.sm),
                                    border: Border.all(
                                        color: AppColors.success.withValues(alpha: 0.3)),
                                  ),
                                  child: Row(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      const Icon(Icons.check_circle_rounded,
                                          color: AppColors.success, size: 16),
                                      const SizedBox(width: 6),
                                      Text(
                                        'Duty Rated (${v.rating}★)',
                                        style: const TextStyle(
                                          color: AppColors.success,
                                          fontWeight: FontWeight.w600,
                                          fontSize: 13,
                                        ),
                                      ),
                                    ],
                                  ),
                                )
                              else
                                SizedBox(
                                  width: double.infinity,
                                  child: OutlinedButton.icon(
                                    onPressed: () =>
                                        showRateDutyDialog(context, ref, v),
                                    icon: const Icon(Icons.star_rounded,
                                        color: AppColors.warning, size: 18),
                                    label: const Text('Rate Service / Duty'),
                                    style: OutlinedButton.styleFrom(
                                      foregroundColor: AppColors.warning,
                                      side: const BorderSide(
                                          color: AppColors.warning),
                                      padding: const EdgeInsets.symmetric(
                                          vertical: 10),
                                    ),
                                  ),
                                ),
                            ],
                            if ((user?.isGuard == true ||
                                user?.isAdmin == true))
                              SizedBox(
                                width: double.infinity,
                                child: ElevatedButton.icon(
                                  onPressed: () async {
                                    final repo =
                                        ref.read(visitorRepositoryProvider);
                                    await repo.confirmExit(v.id);
                                    ref.invalidate(logbookVisitorsProvider);
                                    ref.invalidate(homeRecentVisitorsProvider);
                                    if (context.mounted) {
                                      ScaffoldMessenger.of(context)
                                          .showSnackBar(
                                        SnackBar(
                                          content: Text(
                                              'Gate exit confirmed for ${v.name}!'),
                                          backgroundColor: AppColors.success,
                                        ),
                                      );
                                    }
                                  },
                                  icon: const Icon(Icons.logout_rounded,
                                      size: 16),
                                  label: const Text('Confirm Gate Exit'),
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: v.hasLeftFlat
                                        ? const Color(0xFF00E5BE)
                                        : AppColors.guardPrimary,
                                    foregroundColor: v.hasLeftFlat
                                        ? Colors.black
                                        : Colors.white,
                                    padding: const EdgeInsets.symmetric(
                                        vertical: 10),
                                    elevation: 0,
                                  ),
                                ),
                              ),
                          ],
                          if (!v.isActive &&
                              user?.isResident == true &&
                              v.hasLeftFlat &&
                              v.isVendor) ...[
                            const SizedBox(height: 10),
                            if (v.isRated)
                              Container(
                                width: double.infinity,
                                padding:
                                    const EdgeInsets.symmetric(vertical: 8),
                                decoration: BoxDecoration(
                                  color: AppColors.success
                                      .withValues(alpha: 0.12),
                                  borderRadius:
                                      BorderRadius.circular(AppRadii.sm),
                                  border: Border.all(
                                      color: AppColors.success
                                          .withValues(alpha: 0.3)),
                                ),
                                child: Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    const Icon(Icons.check_circle_rounded,
                                        color: AppColors.success, size: 16),
                                    const SizedBox(width: 6),
                                    Text(
                                      'Duty Rated (${v.rating}★)',
                                      style: const TextStyle(
                                        color: AppColors.success,
                                        fontWeight: FontWeight.w600,
                                        fontSize: 13,
                                      ),
                                    ),
                                  ],
                                ),
                              )
                            else
                              SizedBox(
                                width: double.infinity,
                                child: OutlinedButton.icon(
                                  onPressed: () =>
                                      showRateDutyDialog(context, ref, v),
                                  icon: const Icon(Icons.star_rounded,
                                      color: AppColors.warning, size: 18),
                                  label: const Text('Rate Service / Duty'),
                                  style: OutlinedButton.styleFrom(
                                    foregroundColor: AppColors.warning,
                                    side: const BorderSide(
                                        color: AppColors.warning),
                                    padding: const EdgeInsets.symmetric(
                                        vertical: 10),
                                  ),
                                ),
                              ),
                          ],
                        ],
                      ),
                    );
                  },
                );
              },
              loading: () =>
                  const Center(child: CircularProgressIndicator()),
              error: (e, _) => Center(child: Text('Error: $e')),
            ),
          ),
        ),
      ],
    );
  }

  void _showVisitorSheet(
      BuildContext context, WidgetRef ref, Visitor v, dynamic user) {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        v.name,
                        style: const TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w700,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    const SizedBox(width: 8),
                    StatusBadge(status: v.status),
                  ],
                ),
                const SizedBox(height: 12),
                Text('Phone: ${v.phone}'),
                Text('Destination Flat: ${v.flat}'),
                Text('Purpose: ${v.purpose}'),
                Text('Entry Time: ${Formatters.formatDateTime(v.entryTime)}'),
                if (v.leftFlatTime != null)
                  Text(
                      'Left Flat: ${Formatters.formatDateTime(v.leftFlatTime)}'),
                if (v.exitTime != null)
                  Text('Gate Exit: ${Formatters.formatDateTime(v.exitTime)}'),
                const SizedBox(height: 24),

                // Actions based on role and visitor state
                if (v.isActive) ...[
                  if (user?.isResident == true && v.leftFlatTime == null)
                    ElevatedButton(
                      onPressed: () async {
                        final repo = ref.read(visitorRepositoryProvider);
                        await repo.markLeftFlat(v.id);
                        ref.invalidate(logbookVisitorsProvider);
                        ref.invalidate(homeRecentVisitorsProvider);
                        if (ctx.mounted) {
                          Navigator.pop(ctx);
                          if (v.isVendor) {
                            await showRateDutyDialog(context, ref, v);
                          }
                        }
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.warning,
                        foregroundColor: Colors.black,
                      ),
                      child: const Text('Mark Visitor Left My Flat'),
                    ),
                  if (user?.isResident == true && v.leftFlatTime != null && v.isVendor) ...[
                    if (v.isRated)
                      Container(
                        padding: const EdgeInsets.symmetric(vertical: 10),
                        decoration: BoxDecoration(
                          color: AppColors.success.withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(AppRadii.sm),
                          border: Border.all(
                              color: AppColors.success.withValues(alpha: 0.3)),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Icon(Icons.check_circle_rounded,
                                color: AppColors.success, size: 18),
                            const SizedBox(width: 8),
                            Text(
                              'Duty Rated (${v.rating}★)',
                              style: const TextStyle(
                                color: AppColors.success,
                                fontWeight: FontWeight.bold,
                                fontSize: 14,
                              ),
                            ),
                          ],
                        ),
                      )
                    else
                      ElevatedButton.icon(
                        onPressed: () {
                          Navigator.pop(ctx);
                          showRateDutyDialog(context, ref, v);
                        },
                        icon:
                            const Icon(Icons.star_rounded, color: Colors.black),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.warning,
                          foregroundColor: Colors.black,
                        ),
                        label: const Text('Rate Service / Duty'),
                      ),
                  ],
                  if ((user?.isGuard == true || user?.isAdmin == true))
                    ElevatedButton(
                      onPressed: () async {
                        final repo = ref.read(visitorRepositoryProvider);
                        await repo.confirmExit(v.id);
                        ref.invalidate(logbookVisitorsProvider);
                        if (ctx.mounted) Navigator.pop(ctx);
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.guardPrimary,
                        foregroundColor: Colors.white,
                      ),
                      child: const Text('Confirm Gate Exit'),
                    ),
                ],
              ],
            ),
          ),
        );
      },
    );
  }
}

class _FilterChip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onSelected;

  const _FilterChip({
    required this.label,
    required this.selected,
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context) {
    return ChoiceChip(
      label: Text(label),
      selected: selected,
      onSelected: (_) => onSelected(),
      labelStyle: TextStyle(
        fontSize: 12,
        fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
        color: selected ? Colors.white : AppColors.textDarkSecondary,
      ),
      selectedColor: AppColors.primary,
      backgroundColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadii.pill),
        side: BorderSide(
          color: selected ? AppColors.primary : AppColors.darkBorder,
        ),
      ),
    );
  }
}
