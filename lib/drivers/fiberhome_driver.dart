import 'dart:convert';

import 'package:dio/dio.dart';

import '../core/network/router_http_client.dart';
import '../models/connected_device.dart';
import '../models/router_info.dart';
import '../models/traffic_stats.dart';
import 'router_driver.dart';

/// Driver حقيقي لراوترات FiberHome ONT
/// يدعم سلسلة: HG6145F, HG6245D, HG6243C, AN5506.
/// يتعامل مع AJAX endpoints القياسية لـ FiberHome (/cgi-bin/ajax).
class FiberHomeDriver implements RouterDriver {
  final RouterHttpClient client;
  @override
  final RouterInfo routerInfo;

  String? _sessionId;

  FiberHomeDriver({
    required this.client,
    required this.routerInfo,
  });

  @override
  Future<bool> login(String username, String password) async {
    try {
      // بعض إصدارات FiberHome تطلب sessionid أولاً من صفحة الدخول
      final initRes = await client.dio.get('/cgi-bin/ajax?ajaxmethod=get_refresh_sessionid');
      if (initRes.data is Map && initRes.data['sessionid'] != null) {
        _sessionId = initRes.data['sessionid'].toString();
      } else if (initRes.data is String) {
        final decoded = _tryDecodeJson(initRes.data);
        _sessionId = decoded?['sessionid']?.toString();
      }

      final payload = {
        'username': username,
        'loginpd': base64Encode(utf8.encode(password)),
        'port': '0',
        if (_sessionId != null) 'sessionid': _sessionId!,
      };

      final res = await client.dio.post(
        '/cgi-bin/ajax?ajaxmethod=do_login',
        data: payload,
        options: Options(contentType: Headers.formUrlEncodedContentType),
      );

      final map = _asMap(res.data);
      final loginResult = map?['login_result']?.toString();
      // login_result == '0' تعني نجاح الدخول في واجهات FiberHome
      if (loginResult == '0' || res.statusCode == 200 && res.data.toString().contains('"success"')) {
        return true;
      }

      // محاولة احتياطية بـ endpoint قديم (boa/login)
      final legacy = await client.dio.post(
        '/boaform/admin/formLogin',
        data: {'username': username, 'psd': password},
        options: Options(contentType: Headers.formUrlEncodedContentType),
      );
      return legacy.statusCode == 200 || legacy.statusCode == 302;
    } catch (_) {
      return false;
    }
  }

  @override
  Future<void> logout() async {
    try {
      await client.dio.post(
        '/cgi-bin/ajax?ajaxmethod=do_logout',
        data: {if (_sessionId != null) 'sessionid': _sessionId!},
        options: Options(contentType: Headers.formUrlEncodedContentType),
      );
    } catch (_) {}
    _sessionId = null;
    client.clearSession();
  }

  @override
  Future<TrafficStats> getTrafficStats() async {
    final res = await client.dio.get(
      '/cgi-bin/ajax?ajaxmethod=get_wan_info',
      queryParameters: {if (_sessionId != null) 'sessionid': _sessionId!},
    );
    final map = _asMap(res.data) ?? {};

    final rxBytes = double.tryParse(map['rx_bytes']?.toString() ?? map['BytesReceived']?.toString() ?? '0') ?? 0;
    final txBytes = double.tryParse(map['tx_bytes']?.toString() ?? map['BytesSent']?.toString() ?? '0') ?? 0;
    final uptimeSec = int.tryParse(map['uptime']?.toString() ?? '0') ?? 0;

    return TrafficStats(
      downloadBytes: rxBytes,
      uploadBytes: txBytes,
      downloadSpeedKbps: double.tryParse(map['rx_rate']?.toString() ?? '0') ?? 0,
      uploadSpeedKbps: double.tryParse(map['tx_rate']?.toString() ?? '0') ?? 0,
      uptime: Duration(seconds: uptimeSec),
      fetchedAt: DateTime.now(),
    );
  }

  @override
  Future<List<ConnectedDevice>> getConnectedDevices() async {
    final res = await client.dio.get(
      '/cgi-bin/ajax?ajaxmethod=get_lan_devices',
      queryParameters: {if (_sessionId != null) 'sessionid': _sessionId!},
    );
    final map = _asMap(res.data);
    final rawList = (map?['devices'] ?? map?['LanHosts'] ?? []) as List<dynamic>;

    return rawList.map((item) {
      final d = item is Map ? item : <String, dynamic>{};
      return ConnectedDevice(
        name: (d['HostName'] ?? d['hostname'] ?? 'جهاز متصل').toString(),
        ipAddress: (d['IPAddress'] ?? d['ip'] ?? '').toString(),
        macAddress: (d['MACAddress'] ?? d['mac'] ?? '').toString().toUpperCase(),
        connectionType: (d['InterfaceType'] ?? d['type'] ?? 'Wi-Fi').toString(),
        isBlocked: d['blocked'] == true || d['blocked']?.toString() == '1',
      );
    }).where((d) => d.macAddress.isNotEmpty).toList();
  }

  @override
  Future<bool> setDeviceBlocked(String macAddress, bool blocked) async {
    final res = await client.dio.post(
      '/cgi-bin/ajax?ajaxmethod=set_mac_filter',
      data: {
        'action': blocked ? 'add' : 'delete',
        'mac': macAddress,
        'enable': '1',
        'mode': 'blacklist',
        if (_sessionId != null) 'sessionid': _sessionId!,
      },
      options: Options(contentType: Headers.formUrlEncodedContentType),
    );
    return res.statusCode == 200;
  }

  @override
  Future<bool> changeWifiPassword({required String newPassword, String? ssid}) async {
    final res = await client.dio.post(
      '/cgi-bin/ajax?ajaxmethod=set_wlan_config',
      data: {
        if (ssid != null && ssid.isNotEmpty) 'ssid': ssid,
        'wpa_psk': newPassword,
        if (_sessionId != null) 'sessionid': _sessionId!,
      },
      options: Options(contentType: Headers.formUrlEncodedContentType),
    );
    return res.statusCode == 200;
  }

  @override
  Future<bool> changeAdminPassword({required String oldPassword, required String newPassword}) async {
    final res = await client.dio.post(
      '/cgi-bin/ajax?ajaxmethod=set_user_passwd',
      data: {
        'old_passwd': base64Encode(utf8.encode(oldPassword)),
        'new_passwd': base64Encode(utf8.encode(newPassword)),
        if (_sessionId != null) 'sessionid': _sessionId!,
      },
      options: Options(contentType: Headers.formUrlEncodedContentType),
    );
    return res.statusCode == 200;
  }

  Map<String, dynamic>? _asMap(dynamic data) {
    if (data is Map<String, dynamic>) return data;
    if (data is Map) return data.map((k, v) => MapEntry(k.toString(), v));
    if (data is String) return _tryDecodeJson(data);
    return null;
  }

  Map<String, dynamic>? _tryDecodeJson(String raw) {
    try {
      final decoded = jsonDecode(raw);
      if (decoded is Map<String, dynamic>) return decoded;
    } catch (_) {}
    return null;
  }
}
