import 'package:dio/dio.dart';

class ApiClient {
  final Dio dio;

  // Base URL defaults to localhost for iOS/Mac run, or 10.0.2.2 for Android emulator
  static const String defaultBaseUrl = 'http://localhost:8080/api/v1';
  static const String androidBaseUrl = 'http://10.0.2.2:8080/api/v1';

  ApiClient({String? baseUrl})
      : dio = Dio(
          BaseOptions(
            baseUrl: baseUrl ?? defaultBaseUrl,
            connectTimeout: const Duration(seconds: 5),
            receiveTimeout: const Duration(seconds: 5),
            headers: {
              'Content-Type': 'application/json',
              'Accept': 'application/json',
              'X-User-ID': 'default-user-id', // Simple mock session auth header
            },
          ),
        ) {
    dio.interceptors.add(LogInterceptor(
      request: true,
      requestBody: true,
      responseBody: true,
      error: true,
    ));
  }

  // Helper method to toggle URL for Android Emulator if needed
  void setAndroidBaseUrl() {
    dio.options.baseUrl = androidBaseUrl;
  }
}
