import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/notifications/notification_service.dart';
import '../../data/models/emergency.dart';
import '../../data/models/security_alert.dart';
import '../../data/repositories/providers.dart';

class AlertsState {
  final List<SecurityAlert> anomalies;
  final List<Emergency> emergencies;
  final Set<String> seenAnomalyIds;
  final Set<String> seenEmergencyIds;
  final Set<String> seenLeftFlatVisitorIds;
  final Set<String> seenExitedVisitorIds;
  final Set<int> seenAssignedLockerIds;
  final Set<String> seenWalkinIds;
  final bool isLoading;

  const AlertsState({
    this.anomalies = const [],
    this.emergencies = const [],
    this.seenAnomalyIds = const {},
    this.seenEmergencyIds = const {},
    this.seenLeftFlatVisitorIds = const {},
    this.seenExitedVisitorIds = const {},
    this.seenAssignedLockerIds = const {},
    this.seenWalkinIds = const {},
    this.isLoading = false,
  });

  int get unreadAnomalyCount {
    return anomalies
        .where((a) => !seenAnomalyIds.contains(a.alertKey))
        .length;
  }

  int get unreadEmergencyCount {
    return emergencies
        .where((e) => !seenEmergencyIds.contains(e.id))
        .length;
  }

  int get totalUnreadCount => unreadAnomalyCount + unreadEmergencyCount;

  bool get hasUnread => totalUnreadCount > 0;

  AlertsState copyWith({
    List<SecurityAlert>? anomalies,
    List<Emergency>? emergencies,
    Set<String>? seenAnomalyIds,
    Set<String>? seenEmergencyIds,
    Set<String>? seenLeftFlatVisitorIds,
    Set<String>? seenExitedVisitorIds,
    Set<int>? seenAssignedLockerIds,
    Set<String>? seenWalkinIds,
    bool? isLoading,
  }) {
    return AlertsState(
      anomalies: anomalies ?? this.anomalies,
      emergencies: emergencies ?? this.emergencies,
      seenAnomalyIds: seenAnomalyIds ?? this.seenAnomalyIds,
      seenEmergencyIds: seenEmergencyIds ?? this.seenEmergencyIds,
      seenLeftFlatVisitorIds:
          seenLeftFlatVisitorIds ?? this.seenLeftFlatVisitorIds,
      seenExitedVisitorIds:
          seenExitedVisitorIds ?? this.seenExitedVisitorIds,
      seenAssignedLockerIds:
          seenAssignedLockerIds ?? this.seenAssignedLockerIds,
      seenWalkinIds: seenWalkinIds ?? this.seenWalkinIds,
      isLoading: isLoading ?? this.isLoading,
    );
  }
}

class AlertsNotifier extends Notifier<AlertsState> {
  final NotificationService _notificationService = NotificationService();
  Timer? _pollingTimer;
  bool _hasInitialLoaded = false;
  String? _lastTrackedUser;
  final Set<String> _notifiedPushKeys = {};

  @override
  AlertsState build() {
    ref.onDispose(() {
      _pollingTimer?.cancel();
    });

    _init();
    return const AlertsState();
  }

  Future<void> _init() async {
    await _notificationService.init();
    await fetchAlerts();
    // Poll every 5 seconds for real-time emergencies and anomalies
    _pollingTimer = Timer.periodic(const Duration(seconds: 5), (_) => fetchAlerts());
  }

  Future<void> fetchAlerts({bool showNotification = true}) async {
    final user = ref.read(currentUserProvider).value;
    if (user == null) return;

    final currentUserKey = '${user.username}_${user.role}';
    final isNewUserSession = _lastTrackedUser != currentUserKey;
    if (isNewUserSession) {
      _lastTrackedUser = currentUserKey;
    }

    try {
      final repo = ref.read(analyticsRepositoryProvider);
      final res = await repo.getAnalytics();
      final latestAnomalies = (res['alerts'] as List<SecurityAlert>?) ?? [];
      final latestEmergencies = await repo.getEmergencies();

      // Check visitor movements
      final visitorRepo = ref.read(visitorRepositoryProvider);
      final latestVisitors = await visitorRepo.getVisitors();

      final currentSeenAnomalyIds = Set<String>.from(state.seenAnomalyIds);
      final currentSeenEmergencyIds = Set<String>.from(state.seenEmergencyIds);
      final currentSeenLeftFlatVisitorIds =
          Set<String>.from(state.seenLeftFlatVisitorIds);
      final currentSeenExitedVisitorIds =
          Set<String>.from(state.seenExitedVisitorIds);
      final currentSeenAssignedLockerIds =
          Set<int>.from(state.seenAssignedLockerIds);
      final currentSeenWalkinIds = Set<String>.from(state.seenWalkinIds);

      // On initial load or user switch, initialize push baseline sets so historical alerts aren't spammed
      if (!_hasInitialLoaded || isNewUserSession) {
        _notifiedPushKeys.clear();
        for (final a in latestAnomalies) {
          if (a.type != 'PARCEL_MISSING') {
            _notifiedPushKeys.add(a.alertKey);
          }
        }
        currentSeenEmergencyIds.addAll(latestEmergencies.map((e) => e.id));
        currentSeenLeftFlatVisitorIds.addAll(
            latestVisitors.where((v) => v.hasLeftFlat).map((v) => v.id));
        currentSeenExitedVisitorIds.addAll(latestVisitors
            .where((v) => v.hasExited || v.status == 'exited')
            .map((v) => v.id));
      }

      if (showNotification) {
        // 1. Check for brand new emergencies to trigger push notifications
        for (final em in latestEmergencies) {
          if (!currentSeenEmergencyIds.contains(em.id)) {
            currentSeenEmergencyIds.add(em.id);
            final typeLabel = em.type.toUpperCase().replaceAll('_', ' ');
            final triggerDesc = em.triggeredName != null
                ? 'by ${em.triggeredName} (${em.triggeredFlat ?? em.role ?? ''})'
                : '';
            final body = em.description.isNotEmpty
                ? '${em.description} $triggerDesc'.trim()
                : 'Emergency SOS triggered $triggerDesc'.trim();

            await _notificationService.showNotification(
              id: em.id.hashCode,
              title: '🚨 SOS ALERT: $typeLabel',
              body: body,
            );
          }
        }

        // 2. Check for brand new anomalies (including PARCEL_MISSING)
        for (final anom in latestAnomalies) {
          final anomKey = anom.alertKey;
          if (!_notifiedPushKeys.contains(anomKey)) {
            _notifiedPushKeys.add(anomKey);
            if (anom.type == 'PARCEL_MISSING') {
              final lockerNum = anom.lockerId != null
                  ? 'Locker #${anom.lockerId}'
                  : 'Smart Locker';
              await _notificationService.showNotification(
                id: anomKey.hashCode,
                title: '🚨 PARCEL MISSING: $lockerNum',
                body: anom.message,
              );
            } else if (anom.isCritical || anom.isHigh) {
              await _notificationService.showNotification(
                id: anomKey.hashCode,
                title: '⚠️ Security Anomaly Detected',
                body: anom.message,
              );
            }
          }
        }

        // 3. Visitor transitions
        // Guard/Admin: notify when resident marks visitor left flat
        if (user.isGuard || user.isAdmin) {
          for (final v in latestVisitors) {
            if (v.hasLeftFlat && !v.hasExited) {
              if (!currentSeenLeftFlatVisitorIds.contains(v.id)) {
                currentSeenLeftFlatVisitorIds.add(v.id);
                await _notificationService.showNotification(
                  id: ('left_flat_${v.id}').hashCode,
                  title: '🚶 Visitor Left Flat ${v.flat}',
                  body:
                      '${v.name} has left flat ${v.flat} and is heading to the gate.',
                );
              }
            }
          }
        }

        // Resident: notify when guard confirms visitor gate exit
        if (user.isResident) {
          for (final v in latestVisitors) {
            if (v.hasExited || v.status == 'exited') {
              if (!currentSeenExitedVisitorIds.contains(v.id)) {
                currentSeenExitedVisitorIds.add(v.id);
                await _notificationService.showNotification(
                  id: ('exit_${v.id}').hashCode,
                  title: '🚪 Visitor Left Main Gate',
                  body:
                      '${v.name} has exited the society through the main gate.',
                );
              }
            }
          }
        }
      }

      // 4. Check for smart locker assignments for resident
      Set<int> myCurrentLockerIds = {};
      if (user.isResident) {
        try {
          final lockerRepo = ref.read(lockerRepositoryProvider);
          final allLockers = await lockerRepo.getLockers();
          final myOccupiedLockers = allLockers
              .where((l) =>
                  l.isOccupied &&
                  (l.resident?.trim().toUpperCase() ==
                      user.flat.trim().toUpperCase()))
              .toList();

          myCurrentLockerIds = myOccupiedLockers.map((l) => l.id).toSet();

          if (!_hasInitialLoaded || isNewUserSession) {
            currentSeenAssignedLockerIds.addAll(myCurrentLockerIds);
          } else if (showNotification) {
            for (final l in myOccupiedLockers) {
              if (!currentSeenAssignedLockerIds.contains(l.id)) {
                currentSeenAssignedLockerIds.add(l.id);
                await _notificationService.showNotification(
                  id: ('locker_${l.id}').hashCode,
                  title: '📦 Package Delivered: Locker #${l.id}',
                  body:
                      'A package has been placed in Smart Locker #${l.id} for your flat.',
                );
              }
            }
          }
        } catch (_) {}
      }

      // 5. Check for gate entry requests (walkin queue) for residents (both visitors & vendors)
      if (user.isResident) {
        try {
          final walkinQueue = await visitorRepo.getWalkinQueue();
          final userFlat = user.flat.trim().toUpperCase();
          final waitingRequests = walkinQueue.where((q) {
            final isWaiting = q.status.toLowerCase() == 'waiting';
            final matchesFlat =
                userFlat.isEmpty || q.flat.trim().toUpperCase() == userFlat;
            return isWaiting && matchesFlat;
          }).toList();

          if (!_hasInitialLoaded || isNewUserSession) {
            currentSeenWalkinIds.addAll(waitingRequests.map((q) => q.id));
          } else if (showNotification) {
            for (final req in waitingRequests) {
              if (!currentSeenWalkinIds.contains(req.id)) {
                currentSeenWalkinIds.add(req.id);
                final isVendor = req.name.startsWith('[Vendor]') ||
                    req.purpose.toLowerCase().contains('vendor') ||
                    req.purpose.toLowerCase().contains('service');
                final title = isVendor
                    ? '🔔 Vendor Entry Request: ${req.name}'
                    : '🔔 Visitor Entry Request: ${req.name}';
                final body =
                    '${req.name} is at the main gate requesting entry for ${req.purpose}. Tap to approve or deny.';

                await _notificationService.showNotification(
                  id: ('walkin_${req.id}').hashCode,
                  title: title,
                  body: body,
                );
              }
            }
          }
        } catch (_) {}
      }

      state = state.copyWith(
        anomalies: latestAnomalies,
        emergencies: latestEmergencies,
        seenAnomalyIds: currentSeenAnomalyIds,
        seenEmergencyIds: currentSeenEmergencyIds,
        seenLeftFlatVisitorIds: currentSeenLeftFlatVisitorIds,
        seenExitedVisitorIds: currentSeenExitedVisitorIds,
        seenAssignedLockerIds:
            currentSeenAssignedLockerIds.intersection(myCurrentLockerIds),
        seenWalkinIds: currentSeenWalkinIds,
      );

      _hasInitialLoaded = true;
    } catch (_) {
      // Silently handle transient connection issues during polling
    }
  }

  void markAnomaliesSeen() {
    final allAnomalyIds = state.anomalies
        .map((a) => a.alertKey)
        .toSet();
    state = state.copyWith(
      seenAnomalyIds: <String>{...state.seenAnomalyIds, ...allAnomalyIds},
    );
  }

  void markEmergenciesSeen() {
    final allEmergencyIds = state.emergencies.map((e) => e.id).toSet();
    state = state.copyWith(
      seenEmergencyIds: <String>{...state.seenEmergencyIds, ...allEmergencyIds},
    );
  }

  void markAllSeen() {
    markAnomaliesSeen();
    markEmergenciesSeen();
  }
}

final alertsManagerProvider =
    NotifierProvider<AlertsNotifier, AlertsState>(AlertsNotifier.new);
