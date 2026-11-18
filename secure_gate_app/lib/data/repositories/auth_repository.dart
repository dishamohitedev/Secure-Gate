import '../../core/network/api_client.dart';
import '../../core/network/api_exception.dart';
import '../../core/storage/token_store.dart';
import '../models/user.dart';
import '../demo/demo_data.dart';

abstract class AuthRepository {
  Future<User> login({
    required String username,
    required String password,
    required String role,
  });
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
  }) async {
    final res = await _client.post(
      '/login',
      data: {
        'username': username,
        'password': password,
        'role': role,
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

class DemoAuthRepository implements AuthRepository {
  final TokenStore _tokenStore;
  User? _currentUser;

  DemoAuthRepository(this._tokenStore);

  @override
  Future<User> login({
    required String username,
    required String password,
    required String role,
  }) async {
    await Future.delayed(const Duration(milliseconds: 300));
    final match = DemoData.demoUsers.firstWhere(
      (u) => u.username.toLowerCase() == username.toLowerCase(),
      orElse: () => User(
        username: username,
        role: role,
        name: username,
        society: 'Green Valley',
      ),
    );
    _currentUser = match;
    await _tokenStore.saveToken('demo_token_${match.username}');
    return match;
  }

  @override
  Future<User?> getMe() async {
    final token = await _tokenStore.getToken();
    if (token == null) return null;
    return _currentUser ?? DemoData.demoUsers.first;
  }

  @override
  Future<void> logout() async {
    _currentUser = null;
    await _tokenStore.deleteToken();
  }
}
