class ConnectedDevice {
  final String name;
  final String ipAddress;
  final String macAddress;
  final String connectionType; // Wi-Fi / LAN
  final bool isBlocked;
  final int? rssi;

  const ConnectedDevice({
    required this.name,
    required this.ipAddress,
    required this.macAddress,
    required this.connectionType,
    this.isBlocked = false,
    this.rssi,
  });

  ConnectedDevice copyWith({bool? isBlocked}) {
    return ConnectedDevice(
      name: name,
      ipAddress: ipAddress,
      macAddress: macAddress,
      connectionType: connectionType,
      isBlocked: isBlocked ?? this.isBlocked,
      rssi: rssi,
    );
  }
}
