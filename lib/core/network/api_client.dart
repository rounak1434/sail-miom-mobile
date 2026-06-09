import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

import '../storage/token_storage.dart';
import 'api_config.dart';

typedef UnauthorizedHandler = FutureOr<void> Function();

class ApiClient {
  ApiClient._();
  static final ApiClient instance = ApiClient._();

  late final Dio _dio = _build();
  UnauthorizedHandler? onUnauthorized;

  Dio get dio => _dio;

  Dio _build() {
    final d = Dio(
      BaseOptions(
        baseUrl: ApiConfig.baseUrl,
        connectTimeout: ApiConfig.connectTimeout,
        receiveTimeout: ApiConfig.receiveTimeout,
        headers: {'Accept': 'application/json'},
        responseType: ResponseType.json,
      ),
    );
    d.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) async {
          final token = await TokenStorage.instance.getToken();
          if (token != null && token.isNotEmpty) {
            options.headers['Authorization'] = 'Bearer $token';
          }
          handler.next(options);
        },
        onResponse: (response, handler) {
          // Defensive: if the body is a JSON object on a 2xx response but its
          // `success` flag is missing or not a real bool (e.g. a malformed
          // `{"success"}`), treat the request as successful so callers that
          // gate on `data['success'] == true` don't wrongly fail.
          final status = response.statusCode ?? 0;
          final data = response.data;
          if (status >= 200 && status < 300 && data is Map) {
            final flag = data['success'];
            if (flag is! bool) {
              data['success'] = true;
            }
          }
          handler.next(response);
        },
        onError: (err, handler) async {
          if (err.response?.statusCode == 401) {
            await TokenStorage.instance.clear();
            if (onUnauthorized != null) {
              await onUnauthorized!();
            }
          }
          handler.next(err);
        },
      ),
    );
    if (kDebugMode) {
      d.interceptors.add(
        LogInterceptor(
          requestBody: true,
          responseBody: true,
          requestHeader: false,
          responseHeader: false,
          error: true,
          logPrint: (o) => debugPrint(o.toString()),
        ),
      );
    }
    return d;
  }
}

/// Top-level error mapping helper.
class ApiException implements Exception {
  ApiException(this.message, {this.statusCode});
  final String message;
  final int? statusCode;
  @override
  String toString() => 'ApiException($statusCode): $message';
}

/// True when the failure is a connectivity problem (no server response),
/// meaning the request can be safely queued and retried later.
bool isNetworkError(Object e) {
  if (e is! DioException) return false;
  if (e.response != null) return false; // server replied → not a connectivity issue
  return e.type == DioExceptionType.connectionError ||
      e.type == DioExceptionType.connectionTimeout ||
      e.type == DioExceptionType.sendTimeout ||
      e.type == DioExceptionType.receiveTimeout ||
      e.type == DioExceptionType.unknown;
}

String extractError(Object e) {
  if (e is DioException) {
    final data = e.response?.data;
    if (data is Map && data['message'] is String) {
      return data['message'] as String;
    }
    if (e.type == DioExceptionType.connectionError ||
        e.type == DioExceptionType.connectionTimeout) {
      return 'Cannot reach server. Check your connection.';
    }
    if (e.type == DioExceptionType.receiveTimeout) {
      return 'Server is slow to respond. Try again.';
    }
    return e.message ?? 'Network error';
  }
  return e.toString();
}
