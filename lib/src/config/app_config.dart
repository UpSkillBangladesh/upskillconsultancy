import '../imports/core_imports.dart';
import 'package:dio/dio.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';

class AppConfig {
  AppConfig._();
  static late final Dio dio;

  static String get baseUrl => _getBaseUrl();

  static dynamic _redactSensitive(dynamic data) {
    if (data is Map) {
      return data.map((key, value) {
        final k = key.toString().toLowerCase();
        if (k.contains('password') ||
            k.contains('token') ||
            k.contains('secret') ||
            k.contains('apikey') ||
            k.contains('api_key') ||
            k.contains('authorization')) {
          return MapEntry(key, '***REDACTED***');
        }
        return MapEntry(key, _redactSensitive(value));
      });
    }
    if (data is List) {
      return data.map(_redactSensitive).toList();
    }
    return data;
  }

  static Future<void> init() async {
    dio = Dio(
      BaseOptions(
        baseUrl: _getBaseUrl(),
        connectTimeout: const Duration(seconds: 30),
        receiveTimeout: const Duration(seconds: 30),
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
        },
      ),
    );

    dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) {
          final token = StorageService.instance.getString('uc_auth_token');
          if (token != null && token.isNotEmpty) {
            options.headers['Authorization'] = 'Bearer $token';
          }
          final queryStr = options.queryParameters.isNotEmpty
              ? '?${options.queryParameters.entries.map((e) => '${e.key}=${e.value}').join('&')}'
              : '';
          AppLogger.info(
              '🌐 [DIO] REQUEST[${options.method}] => ${options.baseUrl}${options.path}$queryStr');
          if (options.data != null) {
            AppLogger.info('   📦 PAYLOAD: ${_redactSensitive(options.data)}');
          }
          return handler.next(options);
        },
        onResponse: (response, handler) {
          AppLogger.info(
              '✅ [DIO] RESPONSE[${response.statusCode}] => PATH: ${response.requestOptions.path}');
          AppLogger.info('   📄 DATA: ${_redactSensitive(response.data)}');
          return handler.next(response);
        },
        onError: (DioException e, handler) {
          AppLogger.error(
              '❌ [DIO] ERROR[${e.response?.statusCode}] => PATH: ${e.requestOptions.path}');
          AppLogger.error('   ⚠️ MESSAGE: ${e.message}');
          if (e.response?.data != null) {
            AppLogger.error('   📄 ERROR DATA: ${_redactSensitive(e.response?.data)}');
          }
          return handler.next(e);
        },
      ),
    );
  }

  static String _getBaseUrl() {
    final url = dotenv.get('API_BASE_URL',
        fallback: 'https://www.upskillconsultancy.com/_functions');
    if (url.startsWith('https://upskillconsultancy.com')) {
      return url.replaceFirst('https://upskillconsultancy.com',
          'https://www.upskillconsultancy.com');
    }
    return url;
  }

  static String get stripePublishableKey =>
      dotenv.get('STRIPE_PUBLISHABLE_KEY', fallback: '');
}
