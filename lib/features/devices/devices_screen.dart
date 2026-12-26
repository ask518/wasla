import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../controllers/router_controller.dart';
import '../../core/theme/app_theme.dart';

class DevicesScreen extends StatelessWidget {
  const DevicesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final ctrl = context.watch<RouterController>();

    return Scaffold(
      appBar: AppBar(
        title: Text('الأجهزة المتصلة (${ctrl.devices.length})'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh_rounded),
            onPressed: ctrl.refreshAll,
          ),
        ],
      ),
      body: ctrl.devices.isEmpty
          ? const Center(child: Text('لا توجد أجهزة معروضة حالياً — اسحب للتحديث'))
          : RefreshIndicator(
              onRefresh: ctrl.refreshAll,
              child: ListView.builder(
                padding: const EdgeInsets.all(16),
                itemCount: ctrl.devices.length,
                itemBuilder: (context, index) {
                  final device = ctrl.devices[index];
                  return Card(
                    margin: const EdgeInsets.only(bottom: 12),
                    child: ListTile(
                      leading: CircleAvatar(
                        backgroundColor: device.isBlocked
                            ? AppTheme.danger.withValues(alpha: 0.2)
                            : AppTheme.primary.withValues(alpha: 0.2),
                        child: Icon(
                          device.isBlocked ? Icons.block_rounded : Icons.smartphone_rounded,
                          color: device.isBlocked ? AppTheme.danger : AppTheme.primary,
                        ),
                      ),
                      title: Text(device.name),
                      subtitle: Text('${device.ipAddress} • ${device.macAddress}\n${device.connectionType}'),
                      isThreeLine: true,
                      trailing: FilledButton.tonal(
                        style: FilledButton.styleFrom(
                          foregroundColor: device.isBlocked ? AppTheme.success : AppTheme.danger,
                        ),
                        onPressed: () async {
                          final ok = await ctrl.toggleBlockDevice(device);
                          if (!context.mounted) return;
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                ok
                                    ? (device.isBlocked ? 'تم فك الحظر عن ${device.name}' : 'تم حظر ${device.name}')
                                    : 'فشل تنفيذ الأمر على الراوتر',
                              ),
                            ),
                          );
                        },
                        child: Text(device.isBlocked ? 'فك الحظر' : 'بلوك'),
                      ),
                    ),
                  );
                },
              ),
            ),
    );
  }
}
