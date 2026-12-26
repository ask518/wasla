import 'package:network_info_plus/network_info_plus.dart';

import '../core/network/router_http_client.dart';
import '../models/router_info.dart';
import 'fiberhome_driver.dart';
import 'huawei_driver.dart';
import 'nokia_driver.dart';
import 'router_driver.dart';
import 'zte_driver.dart';

/// يكتشف عنوان الراوتر (Default Gateway) ونوع الشركة/الموديل تلقائياً
/// عن طريق فحص Headers و HTML لصفحة الدخول.
class RouterDetector {
  final NetworkInfo _networkInfo = NetworkInfo();

  Future<String> detectGatewayIp() async {
    try {
      final gw = await _networkInfo.getWifiGatewayIP();
      if (gw != null && gw.isNotEmpty) return gw;
    } catch (_) {}
    return '192.168.1.1';
  }

  Future<RouterDriver> detectAndCreateDriver(String gatewayIp) async {
    final client = RouterHttpClient(gatewayIp: gatewayIp);
    String body = '';
    String serverHeader = '';

    try {
      final res = await client.dio.get('/');
      body = (res.data?.toString() ?? '').toLowerCase();
      serverHeader = (res.headers.value('server') ?? '').toLowerCase();
    } catch (_) {
      // بعض الراوترات تستخدم HTTPS فقط
      final httpsClient = RouterHttpClient(gatewayIp: gatewayIp, useHttps: true);
      try {
        final res = await httpsClient.dio.get('/');
        body = (res.data?.toString() ?? '').toLowerCase();
        serverHeader = (res.headers.value('server') ?? '').toLowerCase();
        return _matchDriver(httpsClient, gatewayIp, body, serverHeader);
      } catch (_) {}
    }

    return _matchDriver(client, gatewayIp, body, serverHeader);
  }

  RouterDriver _matchDriver(
    RouterHttpClient client,
    String gatewayIp,
    String body,
    String serverHeader,
  ) {
    final sig = '$body $serverHeader';

    // FiberHome (HG6145F, HG6245D, HG6243C, AN5506...)
    if (sig.contains('fiberhome') ||
        sig.contains('fh_login') ||
        sig.contains('hg6145') ||
        sig.contains('hg6245') ||
        sig.contains('hg6243') ||
        sig.contains('an5506') ||
        sig.contains('boa/0.94') && sig.contains('fh')) {
      return FiberHomeDriver(
        client: client,
        routerInfo: RouterInfo(
          gatewayIp: gatewayIp,
          vendor: RouterVendor.fiberHome,
          modelName: _extractModel(body, ['hg6145f', 'hg6245d', 'hg6243c', 'an5506'], 'FiberHome ONT'),
        ),
      );
    }

    // Huawei (HG8145V5, HG8245Q2, EG8145V5, DG8045, DN8245V...)
    if (sig.contains('huawei') ||
        sig.contains('hg8145') ||
        sig.contains('hg8245') ||
        sig.contains('eg8145') ||
        sig.contains('dg8045') ||
        sig.contains('dn8245') ||
        sig.contains('hw_ssid')) {
      return HuaweiDriver(
        client: client,
        routerInfo: RouterInfo(
          gatewayIp: gatewayIp,
          vendor: RouterVendor.huawei,
          modelName: _extractModel(body, ['hg8145v5', 'hg8245q2', 'eg8145v5', 'dg8045', 'dn8245v'], 'Huawei ONT'),
        ),
      );
    }

    // ZTE (F660, F670L, H168N, H188A...)
    if (sig.contains('zte') ||
        sig.contains('zxhn') ||
        sig.contains('f660') ||
        sig.contains('f670') ||
        sig.contains('h168n') ||
        sig.contains('h188a')) {
      return ZteDriver(
        client: client,
        routerInfo: RouterInfo(
          gatewayIp: gatewayIp,
          vendor: RouterVendor.zte,
          modelName: _extractModel(body, ['f660', 'f670l', 'h168n', 'h188a'], 'ZTE ONT'),
        ),
      );
    }

    // Nokia / Alcatel-Lucent (G-240W-C, G-140W-C...)
    if (sig.contains('nokia') ||
        sig.contains('alcatel') ||
        sig.contains('g-240w') ||
        sig.contains('g-140w')) {
      return NokiaDriver(
        client: client,
        routerInfo: RouterInfo(
          gatewayIp: gatewayIp,
          vendor: RouterVendor.nokia,
          modelName: _extractModel(body, ['g-240w-c', 'g-140w-c'], 'Nokia ONT'),
        ),
      );
    }

    // Fallback افتراضي لـ FiberHome/Generic إذا لم تتطابق البصمة
    return FiberHomeDriver(
      client: client,
      routerInfo: RouterInfo(
        gatewayIp: gatewayIp,
        vendor: RouterVendor.unknown,
        modelName: 'راوتر فايبر ($gatewayIp)',
      ),
    );
  }

  String _extractModel(String body, List<String> candidates, String fallback) {
    for (final model in candidates) {
      if (body.contains(model)) return model.toUpperCase();
    }
    return fallback;
  }
}
