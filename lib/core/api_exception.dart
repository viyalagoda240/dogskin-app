import 'package:dio/dio.dart';

/// One error type for the whole app. `code` matches the API error codes
/// (e.g. EMAIL_NOT_VERIFIED, CODE_WRONG, VALIDATION_ERROR).
class ApiException implements Exception {
  final String message;
  final String? code;
  final int? statusCode;
  final List<Map<String, dynamic>> details;

  ApiException(this.message, {this.code, this.statusCode, this.details = const []});

  bool get isNetwork => code == 'NETWORK';

  /// First field error, e.g. "password: Password needs a number"
  String get friendly {
    if (details.isNotEmpty) return '${details.first['message']}';
    return message;
  }

  factory ApiException.from(Object error) {
    if (error is ApiException) return error;
    if (error is DioException) {
      final data = error.response?.data;
      if (data is Map && data['error'] is Map) {
        final e = data['error'] as Map;
        return ApiException(
          (e['message'] ?? 'Something went wrong').toString(),
          code: e['code']?.toString(),
          statusCode: error.response?.statusCode,
          details: (e['details'] is List)
              ? (e['details'] as List).whereType<Map>().map((m) => Map<String, dynamic>.from(m)).toList()
              : const [],
        );
      }
      switch (error.type) {
        case DioExceptionType.connectionTimeout:
        case DioExceptionType.sendTimeout:
        case DioExceptionType.receiveTimeout:
        case DioExceptionType.connectionError:
          return ApiException('Cannot reach the server. Check your internet connection. If the server was asleep, wait a minute and try again.', code: 'NETWORK');
        default:
          return ApiException('Server error (${error.response?.statusCode ?? '?'})',
              statusCode: error.response?.statusCode);
      }
    }
    return ApiException(error.toString());
  }

  @override
  String toString() => friendly;
}
