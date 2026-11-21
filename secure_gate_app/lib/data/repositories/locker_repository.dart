import '../../core/network/api_client.dart';
import '../../core/storage/cache_store.dart';
import '../models/locker.dart';

abstract class LockerRepository {
  Future<List<Locker>> getLockers();
  Future<String> assignLocker(int id, String resident);
  Future<void> releaseLocker(int id);
  Future<void> reportMissingParcel(int id, String flat);
}

class ApiLockerRepository implements LockerRepository {
  final ApiClient _client;
  final CacheStore _cache;

  ApiLockerRepository(this._client, this._cache);

  @override
  Future<List<Locker>> getLockers() async {
    try {
      final res = await _client.get('/lockers');
      final data = res.data as Map<String, dynamic>;
      final list = (data['lockers'] as List? ?? [])
          .map((l) => Locker.fromJson(l as Map<String, dynamic>))
          .toList();
      await _cache.putJson('lockers', data['lockers']);
      return list;
    } catch (_) {
      final cached = _cache.getJson('lockers');
      if (cached is List) {
        return cached
            .map((l) => Locker.fromJson(l as Map<String, dynamic>))
            .toList();
      }
      rethrow;
    }
  }

  @override
  Future<String> assignLocker(int id, String resident) async {
    final res = await _client.post(
      '/lockers/$id/assign',
      data: {'resident': resident},
    );
    final data = res.data as Map<String, dynamic>;
    return data['code']?.toString() ?? '';
  }

  @override
  Future<void> releaseLocker(int id) async {
    await _client.post('/lockers/$id/release');
  }

  @override
  Future<void> reportMissingParcel(int id, String flat) async {
    await _client.post(
      '/lockers/$id/report-missing',
      data: {'flat': flat},
    );
  }
}
