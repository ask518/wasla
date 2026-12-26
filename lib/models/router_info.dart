enum RouterVendor {
  fiberHome,
  huawei,
  zte,
  nokia,
  tpLink,
  unknown,
}

class RouterInfo {
  final String gatewayIp;
  final RouterVendor vendor;
  final String modelName;
  final String? firmwareVersion;

  const RouterInfo({
    required this.gatewayIp,
    required this.vendor,
    required this.modelName,
    this.firmwareVersion,
  });

  String get vendorDisplayName {
    switch (vendor) {
      case RouterVendor.fiberHome:
        return 'FiberHome';
      case RouterVendor.huawei:
        return 'Huawei';
      case RouterVendor.zte:
        return 'ZTE';
      case RouterVendor.nokia:
        return 'Nokia';
      case RouterVendor.tpLink:
        return 'TP-Link';
      case RouterVendor.unknown:
        return 'غير معروف';
    }
  }
}
