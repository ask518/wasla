import 'dart:convert';

import 'package:dio/dio.dart';

import '../core/network/router_http_client.dart';
import '../models/connected_device.dart';
import '../models/router_info.dart';
import '../models/traffic_stats.dart';
import 'router_driver.dart';

/// Driver لراوترات Huawei ONT (HG8145V5, HG8245Q2, EG8145V5, DG8045, DN8245V).
class HuaweiDriver implements RouterDriver {
  final RouterHttpClient client;
  @override
  final RouterInfo routerInfo;

  String? _hwToken;

  HuaweiDriver({
    required this.client,
    required this.routerInfo,
  });

  @override
  Future<bool> login(String username, String password) async {
    try {
      final tokenRes = await client.dio.post('/asp/GetRandCount.asp');
      _hwToken = tokenRes.data?.toString().trim();

      final res = await client.dio.post(
        '/login.cgi',
        data: {
          'UserName': username,
          'PassWord': base64Encode(utf8.encode(password)),
          'Language': 'english',
          if (_hwToken != null) 'x.X_HW_Token': _hwToken!,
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
      await client.dio.post('/logout.cgi');
    } catch (_) {}
    _hwToken = null;
    client.clearSession();
  }

  @override
  Future<TrafficStats> getTrafficStats() async {
    final res = await client.dio.get('/html/bbsp/common/wan_list.asp');
    final body = res.data?.toString() ?? '';
    final rxMatch = RegExp(r'BytesReceived\s*[:=]\s*"?(\d+)"?').firstMatch(body);
    final txMatch = RegExp(r'BytesSent\s*[:=]\s*"?(\d+)"?').firstMatch(body);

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
    final res = await client.dio.get('/html/bbsp/common/GetLanUserDevInfo.asp');
    final body = res.data?.toString() ?? '';
    final devices = <ConnectedDevice>[];
    final macRegex = RegExp(r'([0-9A-Fa-f]{2}:){5}[0-9A-Fa-f]{2}');
    final ipRegex = RegExp(r'\b192\.168\.\d+\.\d+\b');

    final macs = macRegex.allMatches(body).map((m) => m.group(0)!.toUpperCase()).toSet().toList();
    final ips = ipRegex.allMatches(body).map((m) => m.group(0)!).toList();

    for (var i = 0; i < macs.length; i++) {
      devices.add(
        ConnectedDevice(
          name: 'Huawei Device ${i + 1}',
          ipAddress: i < ips.length ? ips[i] : '',
          macAddress: macs[i],
          connectionType: 'Wi-Fi / LAN',
        ),
      );
    }
    return devices;
  }

  @override
  Future<bool> setDeviceBlocked(String macAddress, bool blocked) async {
    final res = await client.dio.post(
      '/html/bbsp/macfilter/add.cgi',
      data: {
        'x.SourceMACAddress': macAddress,
        'x.Enable': blocked ? '1' : '0',
        if (_hwToken != null) 'x.X_HW_Token': _hwToken!,
      },
      options: Options(contentType: Headers.formUrlEncodedContentType),
    );
    return res.statusCode == 200;
  }

  @override
  Future<bool> changeWifiPassword({required String newPassword, String? ssid}) async {
    final res = await client.dio.post(
      '/html/amp/wlanbasic/set.cgi',
      data: {
        if (ssid != null && ssid.isNotEmpty) 'x.SSID': ssid,
        'x.PreSharedKey': newPassword,
        if (_hwToken != null) 'x.X_HW_Token': _hwToken!,
      },
      options: Options(contentType: Headers.formUrlEncodedContentType),
    );
    return res.statusCode == 200;
  }

  @override
  Future<bool> changeAdminPassword({required String oldPassword, required String newPassword}) async {
    final res = await client.dio.post(
      '/html/ssmp/accoutcfg/set.cgi',
      data: {
        'x.OldPassword': oldPassword,
        'x.Password': newPassword,
        if (_hwToken != null) 'x.X_HW_Token': _hwToken!,
      },
      options: Options(contentType: Headers.formUrlEncodedContentType),
    );
    return res.statusCode == 200;
  }
}
