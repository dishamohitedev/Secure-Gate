import '../../core/network/api_client.dart';
import '../../core/storage/cache_store.dart';
import '../models/pre_registration.dart';
import '../demo/demo_data.dart';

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

class DemoPreRegRepository implements PreRegRepository {
  @override
  Future<List<PreRegistration>> getPreRegistrations() async {
    await Future.delayed(const Duration(milliseconds: 200));
    return List<PreRegistration>.from(DemoData.preRegistrations);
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
    await Future.delayed(const Duration(milliseconds: 200));
    final prid = 'pr${DateTime.now().millisecondsSinceEpoch % 10000}';
    const otp = '654321';
    final entry = PreRegistration(
      id: prid,
      name: name,
      phone: phone,
      flat: flat,
      date: date,
      time: time,
      purpose: purpose,
      otp: otp,
      status: 'pending',
      createdBy: 'resident_a101',
      createdAt: DateTime.now().toIso8601String(),
    );
    DemoData.preRegistrations.insert(0, entry);
    return {'entry': entry, 'otp': otp};
  }

  @override
  Future<PreRegistration> verifyOtp(String otp) async {
    await Future.delayed(const Duration(milliseconds: 200));
    final match = DemoData.preRegistrations.firstWhere(
      (p) => p.otp == otp.trim() && p.isPending,
      orElse: () => throw Exception('Invalid or already used OTP'),
    );
    return match;
  }
}
