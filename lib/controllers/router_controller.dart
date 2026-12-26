import 'package:flutter/material.dart';

import '../core/security/credentials_store.dart';
import '../core/services/app_update_service.dart';
import '../core/services/auto_refresh_manager.dart';
import '../drivers/router_detector.dart';
import '../drivers/router_driver.dart';
import '../models/connected_device.dart';
import '../models/router_info.dart';
import '../models/traffic_stats.dart';

class RouterController extends ChangeNotifier {
  final RouterDetector _detector = RouterDetector();
  final CredentialsStore _store = CredentialsStore();
  final AutoRefreshManager refreshManager = AutoRefreshManager();
  final AppUpdateService updateService = AppUpdateService();

  RouterDriver? _driver;
  RouterInfo? routerInfo;
  TrafficStats? stats;
  List<ConnectedDevice> devices = [];
  List<ConnectedDevice> newlyConnectedDevices = [];
  AppUpdateInfo? availableUpdate;

  bool isLoading = false;
  bool isConnected = false;
  String? errorMessage;

  Future<bool> connect({
    required String gatewayIp,
    required String username,
    required String password,
    bool remember = true,
  }) async {
    isLoading = true;
    errorMessage = null;
    notifyListeners();

    try {
      final driver = await _detector.detectAndCreateDriver(gatewayIp.trim());
      final ok = await driver.login(username.trim(), password);
      if (!ok) {
        errorMessage = 'فشل تسجيل الدخول للراوتر. تأكد من اليوزر والباسوورد واتصالك بنفس الواي فاي.';
        isLoading = false;
        notifyListeners();
        return false;
      }

      _driver = driver;
      routerInfo = driver.routerInfo;
      isConnected = true;

      if (remember) {
        await _store.save(
          SavedRouterCredentials(
            gatewayIp: gatewayIp.trim(),
            username: username.trim(),
            password: password,
          ),
        );
      }

      await refreshAll();
      return true;
    } catch (e) {
      errorMessage = 'تعذر الاتصال بالراوتر على $gatewayIp';
      isConnected = false;
      return false;
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  Future<String> detectGateway() => _detector.detectGatewayIp();

  Future<SavedRouterCredentials?> loadSavedCredentials() => _store.load();

  Future<void> refreshAll() async {
    final driver = _driver;
    if (driver == null) return;

    try {
      final results = await Future.wait([
        driver.getTrafficStats(),
        driver.getConnectedDevices(),
      ]);
      stats = results[0] as TrafficStats;
      devices = results[1] as List<ConnectedDevice>;
      errorMessage = null;
    } catch (e) {
      errorMessage = 'تعذر تحديث البيانات من الراوتر.';
    }
    notifyListeners();
  }

  Future<bool> toggleBlockDevice(ConnectedDevice device) async {
    final driver = _driver;
    if (driver == null) return false;

    final nextBlocked = !device.isBlocked;
    final ok = await driver.setDeviceBlocked(device.macAddress, nextBlocked);
    if (ok) {
      devices = devices
          .map((d) => d.macAddress == device.macAddress ? d.copyWith(isBlocked: nextBlocked) : d)
          .toList();
      notifyListeners();
    }
    return ok;
  }

  Future<bool> changeWifiPassword({required String newPassword, String? ssid}) async {
    final driver = _driver;
    if (driver == null) return false;
    return driver.changeWifiPassword(newPassword: newPassword, ssid: ssid);
  }

  Future<bool> changeAdminPassword({
    required String oldPassword,
    required String newPassword,
  }) async {
    final driver = _driver;
    if (driver == null) return false;
    return driver.changeAdminPassword(oldPassword: oldPassword, newPassword: newPassword);
  }

  Future<void> disconnect() async {
    await _driver?.logout();
    _driver = null;
    routerInfo = null;
    stats = null;
    devices = [];
    isConnected = false;
    notifyListeners();
  }
}
