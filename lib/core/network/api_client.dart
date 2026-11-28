import 'package:dio/dio.dart';

import '../config/app_branding.dart';

/// Client HTTP terpusat berbasis [Dio] untuk komunikasi ke REST API
/// Web Dashboard Rumah Sakit / Klinik.
///
/// Repository pada masing-masing fitur cukup mengonsumsi [ApiClient] ini
/// saat beralih dari mock data ([AppBranding.useMockData] == false) ke backend.
class ApiClient {
  ApiClient({
    String? baseUrl,
    Dio? dio,
  }) : _dio = dio ??
            Dio(
              BaseOptions(
                baseUrl: baseUrl ?? AppBranding.apiBaseUrl,
                connectTimeout: const Duration(seconds: 15),
                receiveTimeout: const Duration(seconds: 20),
                headers: const {
                  'Accept': 'application/json',
                  'Content-Type': 'application/json',
                },
              ),
            );

  final Dio _dio;
  String? _authToken;

  Dio get client => _dio;

  void setAuthToken(String? token) {
    _authToken = token;
    if (token != null && token.isNotEmpty) {
      _dio.options.headers['Authorization'] = 'Bearer $token';
    } else {
      _dio.options.headers.remove('Authorization');
    }
  }

  bool get hasAuthToken => _authToken != null && _authToken!.isNotEmpty;

  Future<Response<T>> get<T>(
    String path, {
    Map<String, dynamic>? queryParameters,
    Options? options,
  }) {
    return _dio.get<T>(
      path,
      queryParameters: queryParameters,
      options: options,
    );
  }

  Future<Response<T>> post<T>(
    String path, {
    Object? data,
    Map<String, dynamic>? queryParameters,
    Options? options,
  }) {
    return _dio.post<T>(
      path,
      data: data,
      queryParameters: queryParameters,
      options: options,
    );
  }

  Future<Response<T>> put<T>(
    String path, {
    Object? data,
    Map<String, dynamic>? queryParameters,
    Options? options,
  }) {
    return _dio.put<T>(
      path,
      data: data,
      queryParameters: queryParameters,
      options: options,
    );
  }

  Future<Response<T>> delete<T>(
    String path, {
    Object? data,
    Map<String, dynamic>? queryParameters,
    Options? options,
  }) {
    return _dio.delete<T>(
      path,
      data: data,
      queryParameters: queryParameters,
      options: options,
    );
  }
}

/// Representasi galat terstruktur dari backend MCU-Care (`{code, message, details?}`).
class ApiErrorData {
  const ApiErrorData({
    required this.statusCode,
    required this.code,
    required this.message,
    this.details = const {},
  });

  final int? statusCode;
  final String code;
  final String message;
  final Map<String, dynamic> details;

  static ApiErrorData fromDioException(DioException e) {
    final statusCode = e.response?.statusCode;
    final data = e.response?.data;
    if (data is Map<String, dynamic>) {
      final rawCode = (data['code'] as String? ?? '').trim();
      final rawMessage = (data['message'] as String? ?? '').trim();
      final rawDetails = data['details'];
      return ApiErrorData(
        statusCode: statusCode,
        code: rawCode.isNotEmpty ? rawCode : 'HTTP_${statusCode ?? 0}',
        message: rawMessage.isNotEmpty
            ? rawMessage
            : 'Terjadi kesalahan pada server. Silakan coba lagi.',
        details: rawDetails is Map<String, dynamic> ? rawDetails : const {},
      );
    }

    if (e.type == DioExceptionType.connectionTimeout ||
        e.type == DioExceptionType.receiveTimeout ||
        e.type == DioExceptionType.sendTimeout) {
      return const ApiErrorData(
        statusCode: null,
        code: 'TIMEOUT',
        message: 'Koneksi ke server melebihi batas waktu. Periksa jaringan Anda.',
      );
    }

    if (e.type == DioExceptionType.connectionError) {
      return const ApiErrorData(
        statusCode: null,
        code: 'CONNECTION_ERROR',
        message: 'Tidak dapat terhubung ke server klinik. Pastikan server aktif.',
      );
    }

    return ApiErrorData(
      statusCode: statusCode,
      code: 'NETWORK_ERROR',
      message: 'Gagal memproses permintaan ke server.',
    );
  }
}
