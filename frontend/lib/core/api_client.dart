import 'package:dio/dio.dart';

import 'app_exception.dart';
import 'config.dart';
import 'token_storage.dart';

/// Thin wrapper around Dio: adds the JWT, converts errors to [AppException].
class ApiClient {
  ApiClient(this._tokens, {Dio? dio})
    : _dio =
          dio ??
          Dio(
            BaseOptions(
              baseUrl: AppConfig.apiBaseUrl,
              connectTimeout: const Duration(seconds: 10),
              receiveTimeout: const Duration(seconds: 15),
              headers: {'Accept': 'application/json'},
            ),
          ) {
    _dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) async {
          final token = await _tokens.read();
          if (token != null) {
            options.headers['Authorization'] = 'Bearer $token';
          }
          handler.next(options);
        },
      ),
    );
  }

  final Dio _dio;
  final TokenStorage _tokens;

  Future<dynamic> get(String path, {Map<String, dynamic>? query}) =>
      _send(() => _dio.get<dynamic>(path, queryParameters: query));

  Future<dynamic> post(String path, {Object? body}) =>
      _send(() => _dio.post<dynamic>(path, data: body));

  Future<dynamic> put(String path, {Object? body}) =>
      _send(() => _dio.put<dynamic>(path, data: body));

  Future<dynamic> delete(String path) =>
      _send(() => _dio.delete<dynamic>(path));

  Future<dynamic> _send(Future<Response<dynamic>> Function() call) async {
    try {
      final response = await call();
      return response.data;
    } on DioException catch (e) {
      throw _toAppException(e);
    }
  }

  AppException _toAppException(DioException e) {
    final status = e.response?.statusCode;
    final data = e.response?.data;
    // Spring Boot's default error body: {"status":..,"error":..,"message":..}
    if (data is Map &&
        data['message'] is String &&
        (data['message'] as String).isNotEmpty) {
      return AppException(data['message'] as String, statusCode: status);
    }
    switch (e.type) {
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.receiveTimeout:
      case DioExceptionType.sendTimeout:
      case DioExceptionType.connectionError:
        return AppException('Cannot reach the server. Check your connection.');
      default:
        break;
    }
    switch (status) {
      case 401:
        return AppException('Please sign in again.', statusCode: 401);
      case 403:
        return AppException('You do not have access to this.', statusCode: 403);
      case 404:
        return AppException('Not found.', statusCode: 404);
      case 409:
        return AppException(
          'This action conflicts with the current state.',
          statusCode: 409,
        );
    }
    return AppException(
      'Something went wrong. Please try again.',
      statusCode: status,
    );
  }
}
