import '../../core/network/api_client.dart';
import '../../core/network/api_exception.dart';
import '../../core/storage/token_store.dart';
import '../models/user.dart';

abstract class AuthRepository {
  Future<User> login({
    required String username,
    required String password,
    required String role,
    String? society,
  });
  Future<List<String>> getSocieties();
  Future<User?> getMe();
  Future<void> logout();
}

class ApiAuthRepository implements AuthRepository {
  final ApiClient _client;
  final TokenStore _tokenStore;

  ApiAuthRepository(this._client, this._tokenStore);

  @override
  Future<User> login({
    required String username,
    required String password,
    required String role,
    String? society,
  }) async {
    final res = await _client.post(
      '/login',
      data: {
        'username': username,
        'password': password,
        'role': role,
        if (society != null && society.isNotEmpty) 'society': society,
      },
    );
    final data = res.data as Map<String, dynamic>;
    final token = data['token']?.toString() ?? '';
    final userJson = data['user'] as Map<String, dynamic>;
    if (token.isNotEmpty) {
      await _tokenStore.saveToken(token);
    }
    return User.fromJson(userJson, token: token);
  }

  @override
  Future<List<String>> getSocieties() async {
    try {
      final res = await _client.get('/societies');
      final data = res.data as Map<String, dynamic>;
      final list = (data['societies'] as List? ?? [])
          .map((s) => s.toString())
          .toList();
      return list.isNotEmpty
          ? list
          : const ['Green Valley', 'Palm Grove Residency', 'Silver Heights'];
    } catch (_) {
      return const [
        'Green Valley',
        'Palm Grove Residency',
        'Silver Heights',
        'Sunrise Apartments',
        'Royal Meadows',
        'Blue Ridge Society',
      ];
    }
  }

  @override
  Future<User?> getMe() async {
    final hasToken = await _tokenStore.hasToken();
    if (!hasToken) return null;
    try {
      final res = await _client.get('/me');
      final data = res.data as Map<String, dynamic>;
      if (data['success'] == true && data['user'] != null) {
        final token = await _tokenStore.getToken();
        return User.fromJson(data['user'] as Map<String, dynamic>, token: token);
      }
      return null;
    } on ApiException catch (e) {
      if (e.statusCode == 401) {
        await _tokenStore.deleteToken();
        return null;
      }
      rethrow;
    }
  }

  @override
  Future<void> logout() async {
    try {
      await _client.post('/logout');
    } catch (_) {}
    await _tokenStore.deleteToken();
  }
}
