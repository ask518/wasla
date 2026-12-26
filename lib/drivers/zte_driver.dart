import 'package:dio/dio.dart';

import '../core/network/router_http_client.dart';
import '../models/connected_device.dart';
import '../models/router_info.dart';
import '../models/traffic_stats.dart';
import 'router_driver.dart';

/// Driver لراوترات ZTE ONT (F660, F670L, H168N, H188A).
class ZteDriver implements RouterDriver {
  final RouterHttpClient client;
  @override
  final RouterInfo routerInfo;

  String? _sessionToken;

  ZteDriver({
    required this.client,
    required this.routerInfo,
  });

  @override
  Future<bool> login(String username, String password) async {
    try {
      final init = await client.dio.get('/');
      final tokenMatch = RegExp(r'_sessionTOKEN\s*=\s*"([^"]+)"').firstMatch(init.data.toString());
      _sessionToken = tokenMatch?.group(1);

      final res = await client.dio.post(
        '/',
        data: {
          'action': 'login',
          'Username': username,
          'Password': password,
          if (_sessionToken != null) '_sessionTOKEN': _sessionToken!,
        },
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
      await client.dio.post('/?logout=1');
    } catch (_) {}
    _sessionToken = null;
    client.clearSession();
  }

  @override
  Future<TrafficStats> getTrafficStats() async {
    final res = await client.dio.get('/?_type=menuData&_tag=wan_internetstatus_lua.lua');
    final body = res.data?.toString() ?? '';
    final rxMatch = RegExp(r'BytesReceived[^0-9]*(\d+)').firstMatch(body);
    final txMatch = RegExp(r'BytesSent[^0-9]*(\d+)').firstMatch(body);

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
    final res = await client.dio.get('/?_type=menuData&_tag=accessdev_landevs_lua.lua');
    final body = res.data?.toString() ?? '';
    final macRegex = RegExp(r'([0-9A-Fa-f]{2}:){5}[0-9A-Fa-f]{2}');
    final ipRegex = RegExp(r'\b192\.168\.\d+\.\d+\b');

    final macs = macRegex.allMatches(body).map((m) => m.group(0)!.toUpperCase()).toSet().toList();
    final ips = ipRegex.allMatches(body).map((m) => m.group(0)!).toList();

    return List.generate(
      macs.length,
      (i) => ConnectedDevice(
        name: 'ZTE Device ${i + 1}',
        ipAddress: i < ips.length ? ips[i] : '',
        macAddress: macs[i],
        connectionType: 'Wi-Fi / LAN',
      ),
    );
  }

  @override
  Future<bool> setDeviceBlocked(String macAddress, bool blocked) async {
    final res = await client.dio.post(
      '/?_type=menuData&_tag=firewall_macfilter_lua.lua',
      data: {
        'IF_ACTION': blocked ? 'Apply' : 'Delete',
        'MACAddr': macAddress,
        'Enable': blocked ? '1' : '0',
        if (_sessionToken != null) '_sessionTOKEN': _sessionToken!,
      },
      options: Options(contentType: Headers.formUrlEncodedContentType),
    );
    return res.statusCode == 200;
  }

  @override
  Future<bool> changeWifiPassword({required String newPassword, String? ssid}) async {
    final res = await client.dio.post(
      '/?_type=menuData&_tag=wlan_wlanbasic_lua.lua',
      data: {
        'IF_ACTION': 'Apply',
        if (ssid != null && ssid.isNotEmpty) 'ESSID': ssid,
        'KeyPassphrase': newPassword,
        if (_sessionToken != null) '_sessionTOKEN': _sessionToken!,
      },
      options: Options(contentType: Headers.formUrlEncodedContentType),
    );
    return res.statusCode == 200;
  }

  @override
  Future<bool> changeAdminPassword({required String oldPassword, required String newPassword}) async {
    final res = await client.dio.post(
      '/?_type=menuData&_tag=account_admin_lua.lua',
      data: {
        'IF_ACTION': 'Apply',
        'OldPassword': oldPassword,
        'NewPassword': newPassword,
        if (_sessionToken != null) '_sessionTOKEN': _sessionToken!,
      },
      options: Options(contentType: Headers.formUrlEncodedContentType),
    );
    return res.statusCode == 200;
  }
}
