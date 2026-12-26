import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../controllers/router_controller.dart';
import '../../core/theme/app_theme.dart';
import '../devices/devices_screen.dart';
import '../settings/settings_screen.dart';

class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _index = 0;

  @override
  Widget build(BuildContext context) {
    const pages = [
      DashboardScreen(),
      DevicesScreen(),
      SettingsScreen(),
    ];

    return Scaffold(
      body: pages[_index],
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (i) => setState(() => _index = i),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.dashboard_outlined),
            selectedIcon: Icon(Icons.dashboard_rounded),
            label: 'الرئيسية',
          ),
          NavigationDestination(
            icon: Icon(Icons.devices_outlined),
            selectedIcon: Icon(Icons.devices_rounded),
            label: 'الأجهزة',
          ),
          NavigationDestination(
            icon: Icon(Icons.settings_outlined),
            selectedIcon: Icon(Icons.settings_rounded),
            label: 'الإعدادات',
          ),
        ],
      ),
    );
  }
}

class DashboardScreen extends StatelessWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final ctrl = context.watch<RouterController>();
    final info = ctrl.routerInfo;
    final stats = ctrl.stats;

    return Scaffold(
      appBar: AppBar(
        title: Text(info?.modelName ?? 'وصْلة'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh_rounded),
            onPressed: ctrl.refreshAll,
          ),
          IconButton(
            icon: const Icon(Icons.logout_rounded),
            onPressed: ctrl.disconnect,
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: ctrl.refreshAll,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Card(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(Icons.data_usage_rounded, color: AppTheme.primary),
                        const SizedBox(width: 8),
                        Text(
                          'الاستهلاك الفعلي',
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    Text(
                      stats != null ? '${stats.totalGb.toStringAsFixed(2)} GB' : '--',
                      style: Theme.of(context).textTheme.headlineLarge?.copyWith(
                            fontWeight: FontWeight.bold,
                            color: AppTheme.primary,
                          ),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text('تنزيل: ${stats?.downloadGb.toStringAsFixed(2) ?? '--'} GB'),
                        Text('رفع: ${stats?.uploadGb.toStringAsFixed(2) ?? '--'} GB'),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'مدة التشغيل: ${stats?.formattedUptime ?? '--'}',
                      style: const TextStyle(color: Colors.white70),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        children: [
                          const Icon(Icons.devices_rounded, color: AppTheme.success),
                          const SizedBox(height: 8),
                          Text(
                            '${ctrl.devices.length}',
                            style: Theme.of(context).textTheme.headlineSmall,
                          ),
                          const Text('جهاز متصل'),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        children: [
                          const Icon(Icons.router_rounded, color: AppTheme.primary),
                          const SizedBox(height: 8),
                          Text(
                            info?.vendorDisplayName ?? '--',
                            style: Theme.of(context).textTheme.titleLarge,
                          ),
                          Text(info?.gatewayIp ?? '--'),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
