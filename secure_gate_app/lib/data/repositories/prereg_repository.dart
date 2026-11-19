import '../../core/network/api_client.dart';
import '../../core/storage/cache_store.dart';
import '../models/pre_registration.dart';

abstract class PreRegRepository {
  Future<List<PreRegistration>> getPreRegistrations();
  Future<Map<String, dynamic>> createPreRegistration({
    required String name,
    required String phone,
    required String flat,
    required String date,
    required String time,
    required String purpose,
  });
  Future<PreRegistration> verifyOtp(String otp);
}

class ApiPreRegRepository implements PreRegRepository {
  final ApiClient _client;
  final CacheStore _cache;

  ApiPreRegRepository(this._client, this._cache);

  @override
  Future<List<PreRegistration>> getPreRegistrations() async {
    try {
      final res = await _client.get('/pre-register');
      final data = res.data as Map<String, dynamic>;
      final list = (data['entries'] as List? ?? [])
          .map((e) => PreRegistration.fromJson(e as Map<String, dynamic>))
          .toList();
      await _cache.putJson('prereg_list', data['entries']);
      return list;
    } catch (_) {
      final cached = _cache.getJson('prereg_list');
      if (cached is List) {
        return cached
            .map((e) => PreRegistration.fromJson(e as Map<String, dynamic>))
            .toList();
      }
      rethrow;
    }
  }

  @override
  Future<Map<String, dynamic>> createPreRegistration({
    required String name,
    required String phone,
    required String flat,
    required String date,
    required String time,
    required String purpose,
  }) async {
    final res = await _client.post(
      '/pre-register',
      data: {
        'name': name,
        'phone': phone,
        'flat': flat,
        'date': date,
        'time': time,
        'purpose': purpose,
      },
    );
    final data = res.data as Map<String, dynamic>;
    return {
      'entry': PreRegistration.fromJson(data['entry'] as Map<String, dynamic>),
      'otp': data['otp']?.toString() ?? '',
    };
  }

  @override
  Future<PreRegistration> verifyOtp(String otp) async {
    final res = await _client.post(
      '/pre-register/verify',
      data: {'otp': otp.trim()},
    );
    final data = res.data as Map<String, dynamic>;
    return PreRegistration.fromJson(
        data['pre_registered'] as Map<String, dynamic>);
  }
}
