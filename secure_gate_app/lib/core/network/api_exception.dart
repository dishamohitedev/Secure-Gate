import 'package:dio/dio.dart';

class ApiException implements Exception {
  final String message;
  final int? statusCode;
  final bool offline;
  final dynamic details;

  const ApiException({
    required this.message,
    this.statusCode,
    this.offline = false,
    this.details,
  });

  int? get status => statusCode;

  factory ApiException.from(Object e) {
    if (e is DioException) {
      final net = e.type == DioExceptionType.connectionError ||
          e.type == DioExceptionType.connectionTimeout ||
          e.type == DioExceptionType.receiveTimeout ||
          e.type == DioExceptionType.sendTimeout;
      if (net) {
        return const ApiException(
          message: "Can't reach the server. Check your connection.",
          offline: true,
        );
      }
      final d = e.response?.data;
      final msg = d is Map && d['message'] is String
          ? d['message'] as String
          : (e.message ?? 'Something went wrong');
      return ApiException(
        message: msg,
        statusCode: e.response?.statusCode,
        details: d,
      );
    }
    if (e is ApiException) return e;
    return ApiException(message: e.toString());
  }

  @override
  String toString() => 'ApiException(statusCode: $statusCode, message: $message)';
}
