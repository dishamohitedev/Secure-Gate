import '../../core/network/api_client.dart';
import '../../core/storage/cache_store.dart';
import '../models/stats.dart';
import '../models/security_alert.dart';
import '../models/emergency.dart';
import '../models/blacklist_item.dart';
import '../models/trusted_phone.dart';

abstract class AnalyticsRepository {
  Future<Map<String, dynamic>> getAnalytics();
  Future<void> ackAlert(String type, String message, {String? id});
  Future<void> ackAllCurrentAlerts();

  Future<List<Emergency>> getEmergencies();
  Future<Emergency> sendEmergency({
    required String type,
    String? description,
    String? triggeredName,
    String? triggeredFlat,
  });
  Future<void> deleteEmergency(String id);

  Future<List<BlacklistItem>> getBlacklist();
  Future<void> addBlacklist({required String phone, required String reason});
  Future<void> deleteBlacklist(int id);

  Future<List<TrustedPhone>> getTrustedPhones();
  Future<void> addTrustedPhone({required String phone, required String flat});
  Future<void> deleteTrustedPhone(int id);
}

class ApiAnalyticsRepository implements AnalyticsRepository {
  final ApiClient _client;
  final CacheStore _cache;

  ApiAnalyticsRepository(this._client, this._cache);

  @override
  Future<Map<String, dynamic>> getAnalytics() async {
    try {
      final res = await _client.get('/analytics');
      final data = res.data as Map<String, dynamic>;
      final stats =
          SocietyStats.fromJson(data['stats'] as Map<String, dynamic>? ?? {});
      final alerts = (data['alerts'] as List? ?? [])
          .map((a) => SecurityAlert.fromJson(a as Map<String, dynamic>))
          .toList();
      await _cache.putJson('analytics_stats', data['stats']);
      await _cache.putJson('analytics_alerts', data['alerts']);
      return {'stats': stats, 'alerts': alerts};
    } catch (_) {
      final cachedStats = _cache.getJson('analytics_stats');
      final cachedAlerts = _cache.getJson('analytics_alerts');
      final stats = cachedStats is Map<String, dynamic>
          ? SocietyStats.fromJson(cachedStats)
          : const SocietyStats();
      final alerts = cachedAlerts is List
          ? cachedAlerts
              .map((a) => SecurityAlert.fromJson(a as Map<String, dynamic>))
              .toList()
          : <SecurityAlert>[];
      return {'stats': stats, 'alerts': alerts};
    }
  }

  @override
  Future<void> ackAlert(String type, String message, {String? id}) async {
    await _client.post(
      '/alerts/ack',
      data: {'id': id, 'type': type, 'message': message},
    );
  }

  @override
  Future<void> ackAllCurrentAlerts() async {
    await _client.post('/alerts/ack-current');
  }

  @override
  Future<List<Emergency>> getEmergencies() async {
    try {
      final res = await _client.get('/emergencies');
      final data = res.data as Map<String, dynamic>;
      final list = (data['emergencies'] as List? ?? [])
          .map((e) => Emergency.fromJson(e as Map<String, dynamic>))
          .toList();
      await _cache.putJson('emergencies', data['emergencies']);
      return list;
    } catch (_) {
      final cached = _cache.getJson('emergencies');
      if (cached is List) {
        return cached
            .map((e) => Emergency.fromJson(e as Map<String, dynamic>))
            .toList();
      }
      rethrow;
    }
  }

  @override
  Future<Emergency> sendEmergency({
    required String type,
    String? description,
    String? triggeredName,
    String? triggeredFlat,
  }) async {
    final res = await _client.post(
      '/emergency',
      data: {
        'type': type,
        'description': description ?? '',
        'triggered_name': ?triggeredName,
        'triggered_flat': ?triggeredFlat,
      },
    );
    final data = res.data as Map<String, dynamic>;
    return Emergency.fromJson(data['alert'] as Map<String, dynamic>);
  }

  @override
  Future<void> deleteEmergency(String id) async {
    await _client.delete('/emergencies/$id');
  }

  @override
  Future<List<BlacklistItem>> getBlacklist() async {
    try {
      final res = await _client.get('/blacklist');
      final data = res.data as Map<String, dynamic>;
      final list = (data['blacklist'] as List? ?? [])
          .map((b) => BlacklistItem.fromJson(b as Map<String, dynamic>))
          .toList();
      await _cache.putJson('blacklist', data['blacklist']);
      return list;
    } catch (_) {
      final cached = _cache.getJson('blacklist');
      if (cached is List) {
        return cached
            .map((b) => BlacklistItem.fromJson(b as Map<String, dynamic>))
            .toList();
      }
      rethrow;
    }
  }

  @override
  Future<void> addBlacklist({
    required String phone,
    required String reason,
  }) async {
    await _client.post(
      '/blacklist',
      data: {'phone': phone, 'reason': reason},
    );
  }

  @override
  Future<void> deleteBlacklist(int id) async {
    await _client.delete('/blacklist/$id');
  }

  @override
  Future<List<TrustedPhone>> getTrustedPhones() async {
    try {
      final res = await _client.get('/trusted-phones');
      final data = res.data as Map<String, dynamic>;
      final list = (data['trusted'] as List? ?? [])
          .map((t) => TrustedPhone.fromJson(t as Map<String, dynamic>))
          .toList();
      return list;
    } catch (_) {
      return [];
    }
  }

  @override
  Future<void> addTrustedPhone({
    required String phone,
    required String flat,
  }) async {
    await _client.post(
      '/trusted-phones',
      data: {'phone': phone, 'flat': flat},
    );
  }

  @override
  Future<void> deleteTrustedPhone(int id) async {
    await _client.delete('/trusted-phones/$id');
  }
}
