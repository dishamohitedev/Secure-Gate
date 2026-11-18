import 'package:dio/dio.dart';
import '../storage/token_store.dart';
import 'api_exception.dart';

class ApiClient {
  final Dio _dio;
  final TokenStore tokenStore;
  final String Function() getBaseUrl;

  ApiClient({
    required this.tokenStore,
    required this.getBaseUrl,
    Dio? dio,
  })  : _dio = dio ?? Dio() {
    _dio.options = BaseOptions(
      baseUrl: getBaseUrl(),
      connectTimeout: const Duration(seconds: 15),
      receiveTimeout: const Duration(seconds: 15),
      headers: {
        'Accept': 'application/json',
        'Content-Type': 'application/json',
      },
    );

    _dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) async {
          // Dynamic base URL if changed in settings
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

  ApiException _handleDioError(DioException e) {
    final status = e.response?.statusCode;
    final data = e.response?.data;
    String msg = 'An unexpected network error occurred';
    if (data is Map && data['message'] != null) {
      msg = data['message'].toString();
    } else if (e.message != null && e.message!.isNotEmpty) {
      msg = e.message!;
    }
    return ApiException(message: msg, statusCode: status, details: data);
  }

  Future<Response<T>> get<T>(
    String path, {
    Map<String, dynamic>? queryParameters,
    Options? options,
  }) async {
    try {
      return await _dio.get<T>(path,
          queryParameters: queryParameters, options: options);
    } on DioException catch (e) {
      throw _handleDioError(e);
    }
  }

  Future<Response<T>> post<T>(
    String path, {
    dynamic data,
    Map<String, dynamic>? queryParameters,
    Options? options,
  }) async {
    try {
      return await _dio.post<T>(path,
          data: data, queryParameters: queryParameters, options: options);
    } on DioException catch (e) {
      throw _handleDioError(e);
    }
  }

  Future<Response<T>> patch<T>(
    String path, {
    dynamic data,
    Map<String, dynamic>? queryParameters,
    Options? options,
  }) async {
    try {
      return await _dio.patch<T>(path,
          data: data, queryParameters: queryParameters, options: options);
    } on DioException catch (e) {
      throw _handleDioError(e);
    }
  }

  Future<Response<T>> delete<T>(
    String path, {
    dynamic data,
    Map<String, dynamic>? queryParameters,
    Options? options,
  }) async {
    try {
      return await _dio.delete<T>(path,
          data: data, queryParameters: queryParameters, options: options);
    } on DioException catch (e) {
      throw _handleDioError(e);
    }
  }
}
