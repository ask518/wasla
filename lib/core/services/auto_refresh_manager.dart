import 'dart:async';

import '../../models/connected_device.dart';

/// يدير التحديث التلقائي الدوري للراوتر واكتشاف أي جهاز جديد يتصل بالشبكة.
class AutoRefreshManager {
  Timer? _timer;
  Set<String> _knownMacs = {};
  bool isEnabled = true;

  void start({
    required Duration interval,
    required Future<void> Function() onTick,
  }) {
    stop();
    if (!isEnabled) return;
    _timer = Timer.periodic(interval, (_) {
      onTick();
    });
  }

  void stop() {
    _timer?.cancel();
    _timer = null;
  }

  /// يُرجع قائمة بالأجهزة الجديدة التي لم تكن متصلة في التحديث السابق.
  List<ConnectedDevice> detectNewDevices(List<ConnectedDevice> current) {
    final currentMacs = current.map((d) => d.macAddress.toUpperCase()).toSet();
    if (_knownMacs.isEmpty) {
      _knownMacs = currentMacs;
      return const [];
    }

    final newlyJoined = current
        .where((d) => !_knownMacs.contains(d.macAddress.toUpperCase()))
        .toList();
    _knownMacs = currentMacs;
    return newlyJoined;
  }

  void resetKnownDevices() {
    _knownMacs.clear();
  }
}
