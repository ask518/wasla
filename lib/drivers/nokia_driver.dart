import 'package:dio/dio.dart';

import '../core/network/router_http_client.dart';
import '../models/connected_device.dart';
import '../models/router_info.dart';
import '../models/traffic_stats.dart';
import 'router_driver.dart';

/// Driver لراوترات Nokia / Alcatel-Lucent ONT (G-240W-C, G-140W-C).
class NokiaDriver implements RouterDriver {
  final RouterHttpClient client;
  @override
  final RouterInfo routerInfo;

  NokiaDriver({
    required this.client,
    required this.routerInfo,
  });

  @override
  Future<bool> login(String username, String password) async {
    try {
      final res = await client.dio.post(
        '/login.cgi',
        data: {'name': username, 'pswd': password},
        options: Options(contentType: Headers.formUrlEncodedContentType),
      );
      return res.statusCode == 200 || res.statusCode == 302;
    } catch (_) {
      return false;
    }
  }

  @override
  Future<void> logout() async {
    try {
      await client.dio.get('/logout.cgi');
    } catch (_) {}
    client.clearSession();
  }

  @override
  Future<TrafficStats> getTrafficStats() async {
    final res = await client.dio.get('/wan_status.cgi');
    final body = res.data?.toString() ?? '';
    final rxMatch = RegExp(r'rx_bytes[^0-9]*(\d+)').firstMatch(body);
    final txMatch = RegExp(r'tx_bytes[^0-9]*(\d+)').firstMatch(body);

    return TrafficStats(
      downloadBytes: double.tryParse(rxMatch?.group(1) ?? '0') ?? 0,
      uploadBytes: double.tryParse(txMatch?.group(1) ?? '0') ?? 0,
      downloadSpeedKbps: 0,
      uploadSpeedKbps: 0,
      uptime: Duration.zero,
      fetchedAt: DateTime.now(),
    );
  }

  @override
  Future<List<ConnectedDevice>> getConnectedDevices() async {
    final res = await client.dio.get('/lan_devices.cgi');
    final body = res.data?.toString() ?? '';
    final macRegex = RegExp(r'([0-9A-Fa-f]{2}:){5}[0-9A-Fa-f]{2}');
    final ipRegex = RegExp(r'\b192\.168\.\d+\.\d+\b');

    final macs = macRegex.allMatches(body).map((m) => m.group(0)!.toUpperCase()).toSet().toList();
    final ips = ipRegex.allMatches(body).map((m) => m.group(0)!).toList();

    return List.generate(
      macs.length,
      (i) => ConnectedDevice(
        name: 'Nokia Device ${i + 1}',
        ipAddress: i < ips.length ? ips[i] : '',
        macAddress: macs[i],
        connectionType: 'Wi-Fi / LAN',
      ),
    );
  }

  @override
  Future<bool> setDeviceBlocked(String macAddress, bool blocked) async {
    final res = await client.dio.post(
      '/mac_filter.cgi',
      data: {'mac': macAddress, 'enable': blocked ? '1' : '0'},
      options: Options(contentType: Headers.formUrlEncodedContentType),
    );
    return res.statusCode == 200;
  }

  @override
  Future<bool> changeWifiPassword({required String newPassword, String? ssid}) async {
    final res = await client.dio.post(
      '/wlan_security.cgi',
      data: {
        if (ssid != null && ssid.isNotEmpty) 'ssid': ssid,
        'psk': newPassword,
      },
      options: Options(contentType: Headers.formUrlEncodedContentType),
    );
    return res.statusCode == 200;
  }

  @override
  Future<bool> changeAdminPassword({required String oldPassword, required String newPassword}) async {
    final res = await client.dio.post(
      '/admin_password.cgi',
      data: {'old_pswd': oldPassword, 'new_pswd': newPassword},
      options: Options(contentType: Headers.formUrlEncodedContentType),
    );
    return res.statusCode == 200;
  }
}
