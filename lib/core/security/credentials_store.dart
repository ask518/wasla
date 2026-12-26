import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class SavedRouterCredentials {
  final String gatewayIp;
  final String username;
  final String password;

  const SavedRouterCredentials({
    required this.gatewayIp,
    required this.username,
    required this.password,
  });
}

/// يحفظ بيانات دخول الراوتر مشفرة على جهاز المستخدم فقط (Android Keystore).
class CredentialsStore {
  static const _kGateway = 'wasla_gateway_ip';
  static const _kUsername = 'wasla_username';
  static const _kPassword = 'wasla_password';

  final FlutterSecureStorage _storage = const FlutterSecureStorage(
    aOptions: AndroidOptions(encryptedSharedPreferences: true),
  );

  Future<void> save(SavedRouterCredentials creds) async {
    await _storage.write(key: _kGateway, value: creds.gatewayIp);
    await _storage.write(key: _kUsername, value: creds.username);
    await _storage.write(key: _kPassword, value: creds.password);
  }

  Future<SavedRouterCredentials?> load() async {
    final gateway = await _storage.read(key: _kGateway);
    final username = await _storage.read(key: _kUsername);
    final password = await _storage.read(key: _kPassword);
    if (gateway == null || username == null || password == null) {
      return null;
    }
    return SavedRouterCredentials(
      gatewayIp: gateway,
      username: username,
      password: password,
    );
  }

  Future<void> clear() async {
    await _storage.delete(key: _kGateway);
    await _storage.delete(key: _kUsername);
    await _storage.delete(key: _kPassword);
  }
}
