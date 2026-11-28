import 'package:dio/dio.dart';
import '../storage/token_store.dart';
import 'api_exception.dart';

class ApiClient {
  final Dio _dio;
  final TokenStore tokenStore;
  final String Function() getBaseUrl;
  final void Function(String newBaseUrl)? onBaseUrlChanged;

  ApiClient({
    required this.tokenStore,
    required this.getBaseUrl,
    this.onBaseUrlChanged,
    Dio? dio,
  }) : _dio = dio ?? Dio() {
    _dio.options = BaseOptions(
      baseUrl: getBaseUrl(),
      connectTimeout: const Duration(seconds: 4),
      receiveTimeout: const Duration(seconds: 4),
      headers: {
        'Accept': 'application/json',
        'Content-Type': 'application/json',
      },
    );

    _dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) async {
          options.baseUrl = getBaseUrl();
          final token = await tokenStore.getToken();
          if (token != null && token.isNotEmpty) {
            options.headers['Authorization'] = 'Bearer $token';
          }
          return handler.next(options);
        },
        onError: (DioException err, handler) async {
          if (err.response?.statusCode == 401) {
            await tokenStore.deleteToken();
          }
          return handler.next(err);
        },
      ),
    );
  }

  bool _isConnectionError(DioException e) {
    return e.type == DioExceptionType.connectionError ||
        e.type == DioExceptionType.connectionTimeout ||
        e.type == DioExceptionType.sendTimeout ||
        e.type == DioExceptionType.receiveTimeout;
  }

  List<String> _candidateUrls(String current) {
    const list = [
      'http://192.168.1.42:5000/api',
      'http://192.168.1.43:5000/api',
      'http://127.0.0.1:5000/api',
      'http://10.88.116.89:5000/api',
      'http://10.0.2.2:5000/api',
    ];
    return list.where((u) => u != current).toList();
  }

  Future<Response<T>> _execute<T>(
    Future<Response<T>> Function(Dio dio) requestFn,
  ) async {
    final currentBase = getBaseUrl();
    _dio.options.baseUrl = currentBase;

    try {
      return await requestFn(_dio);
    } on DioException catch (e) {
      if (_isConnectionError(e)) {
        // Try fallback candidates
        for (final alt in _candidateUrls(currentBase)) {
          try {
            final fallbackDio = Dio(BaseOptions(
              baseUrl: alt,
              connectTimeout: const Duration(seconds: 3),
              receiveTimeout: const Duration(seconds: 3),
              headers: {
                'Accept': 'application/json',
                'Content-Type': 'application/json',
              },
            ));
            final token = await tokenStore.getToken();
            if (token != null && token.isNotEmpty) {
              fallbackDio.options.headers['Authorization'] = 'Bearer $token';
            }
            final res = await requestFn(fallbackDio);
            _dio.options.baseUrl = alt;
            onBaseUrlChanged?.call(alt);
            return res;
          } catch (_) {
            // Continue trying next candidate
          }
        }
      }
      throw ApiException.from(e);
    } catch (e) {
      if (e is ApiException) rethrow;
      throw ApiException(message: e.toString());
    }
  }

  Future<Response<T>> get<T>(
    String path, {
    Map<String, dynamic>? queryParameters,
    Options? options,
  }) =>
      _execute((dio) =>
          dio.get<T>(path, queryParameters: queryParameters, options: options));

  Future<Response<T>> post<T>(
    String path, {
    dynamic data,
    Map<String, dynamic>? queryParameters,
    Options? options,
  }) =>
      _execute((dio) => dio.post<T>(path,
          data: data, queryParameters: queryParameters, options: options));

  Future<Response<T>> patch<T>(
    String path, {
    dynamic data,
    Map<String, dynamic>? queryParameters,
    Options? options,
  }) =>
      _execute((dio) => dio.patch<T>(path,
          data: data, queryParameters: queryParameters, options: options));

  Future<Response<T>> delete<T>(
    String path, {
    dynamic data,
    Map<String, dynamic>? queryParameters,
    Options? options,
  }) =>
      _execute((dio) => dio.delete<T>(path,
          data: data, queryParameters: queryParameters, options: options));

  static Future<bool> ping(String baseUrl) async {
    try {
      final dio = Dio(BaseOptions(
        baseUrl: baseUrl,
        connectTimeout: const Duration(seconds: 3),
        receiveTimeout: const Duration(seconds: 3),
      ));
      final res = await dio.get('/me');
      return res.statusCode == 200 || res.statusCode == 401;
    } catch (_) {
      return false;
    }
  }
}
