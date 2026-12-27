/// Error shown to the user. Repositories throw this for any failure, so the
/// UI never depends on Dio, HTTP codes or the backend's error format.
class AppException implements Exception {
  AppException(this.message, {this.statusCode});

  final String message;
  final int? statusCode;

  bool get isUnauthorized => statusCode == 401;

  @override
  String toString() => message;
}
