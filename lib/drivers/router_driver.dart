import '../models/connected_device.dart';
import '../models/router_info.dart';
import '../models/traffic_stats.dart';

/// العقد الموحد (Adapter Interface) لكل موديلات راوترات الفايبر.
/// كل شركة (FiberHome, Huawei, ZTE, Nokia) ليها Driver مستقل يطبق نفس الوظائف.
abstract class RouterDriver {
  RouterInfo get routerInfo;

  /// تسجيل الدخول وإدارة الجلسة (Cookies / Token / CSRF).
  Future<bool> login(String username, String password);

  /// تسجيل الخروج وتنظيف الجلسة.
  Future<void> logout();

  /// قراءة الاستهلاك الفعلي ومدة التشغيل من الراوتر.
  Future<TrafficStats> getTrafficStats();

  /// جلب الأجهزة المتصلة حالياً (Wi-Fi + LAN).
  Future<List<ConnectedDevice>> getConnectedDevices();

  /// حظر أو فك حظر جهاز باستخدام عنوان MAC.
  Future<bool> setDeviceBlocked(String macAddress, bool blocked);

  /// تغيير كلمة مرور الواي فاي.
  Future<bool> changeWifiPassword({
    required String newPassword,
    String? ssid,
  });

  /// تغيير كلمة مرور صفحة إعدادات الراوتر.
  Future<bool> changeAdminPassword({
    required String oldPassword,
    required String newPassword,
  });
}
