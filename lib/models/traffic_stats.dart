class TrafficStats {
  final double downloadBytes;
  final double uploadBytes;
  final double downloadSpeedKbps;
  final double uploadSpeedKbps;
  final Duration uptime;
  final DateTime fetchedAt;

  const TrafficStats({
    required this.downloadBytes,
    required this.uploadBytes,
    required this.downloadSpeedKbps,
    required this.uploadSpeedKbps,
    required this.uptime,
    required this.fetchedAt,
  });

  double get downloadGb => downloadBytes / (1024 * 1024 * 1024);
  double get uploadGb => uploadBytes / (1024 * 1024 * 1024);
  double get totalGb => downloadGb + uploadGb;

  String get formattedUptime {
    final days = uptime.inDays;
    final hours = uptime.inHours.remainder(24);
    final minutes = uptime.inMinutes.remainder(60);
    if (days > 0) return '$days يوم، $hours ساعة';
    if (hours > 0) return '$hours ساعة، $minutes دقيقة';
    return '$minutes دقيقة';
  }
}
