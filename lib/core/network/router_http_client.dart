import 'dart:io';

import 'package:cookie_jar/cookie_jar.dart';
import 'package:dio/dio.dart';
import 'package:dio/io.dart';
import 'package:dio_cookie_manager/dio_cookie_manager.dart';

/// عميل HTTP محلي مخصص للتعامل المباشر مع صفحات الراوترات على الشبكة الداخلية
/// (يدعم Cookies/Session ويتجاوز شهادات SSL الذاتية الخاصة بصفحات الراوتر المحلية فقط).
class RouterHttpClient {
  late final Dio dio;
  final CookieJar cookieJar = CookieJar();
  final String gatewayIp;
  final bool useHttps;

  RouterHttpClient({
    required this.gatewayIp,
    this.useHttps = false,
  }) {
    final scheme = useHttps ? 'https' : 'http';
    dio = Dio(
      BaseOptions(
        baseUrl: '$scheme://$gatewayIp',
        connectTimeout: const Duration(seconds: 8),
        receiveTimeout: const Duration(seconds: 12),
        followRedirects: true,
        validateStatus: (status) => status != null && status < 500,
        headers: {
          'User-Agent': 'Mozilla/5.0 (Linux; Android 14) Wasla/1.0',
          'Accept': 'text/html,application/xhtml+xml,application/json,*/*',
        },
      ),
    );

    dio.interceptors.add(CookieManager(cookieJar));

    // الراوترات المنزلية بتستخدم شهادات Self-signed على 192.168.1.1
    final adapter = dio.httpClientAdapter;
    if (adapter is IOHttpClientAdapter) {
      adapter.createHttpClient = () {
        final client = HttpClient();
        client.badCertificateCallback =
            (X509Certificate cert, String host, int port) {
          return host == gatewayIp;
        };
        return client;
      };
    }
  }

  void clearSession() {
    cookieJar.deleteAll();
  }
}
