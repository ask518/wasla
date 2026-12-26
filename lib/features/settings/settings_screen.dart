import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../controllers/router_controller.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final _ssidCtrl = TextEditingController();
  final _wifiPassCtrl = TextEditingController();
  final _oldAdminPassCtrl = TextEditingController();
  final _newAdminPassCtrl = TextEditingController();

  @override
  void dispose() {
    _ssidCtrl.dispose();
    _wifiPassCtrl.dispose();
    _oldAdminPassCtrl.dispose();
    _newAdminPassCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ctrl = context.read<RouterController>();

    return Scaffold(
      appBar: AppBar(title: const Text('الإعدادات والأمان')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text('تغيير باسوورد الواي فاي', style: Theme.of(context).textTheme.titleMedium),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _ssidCtrl,
                    decoration: const InputDecoration(labelText: 'اسم الشبكة (اختياري)'),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: _wifiPassCtrl,
                    obscureText: true,
                    decoration: const InputDecoration(labelText: 'كلمة مرور الواي فاي الجديدة'),
                  ),
                  const SizedBox(height: 12),
                  FilledButton(
                    onPressed: () async {
                      if (_wifiPassCtrl.text.length < 8) return;
                      final ok = await ctrl.changeWifiPassword(
                        ssid: _ssidCtrl.text.trim(),
                        newPassword: _wifiPassCtrl.text,
                      );
                      if (!context.mounted) return;
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(ok ? 'تم تحديث باسوورد الواي فاي' : 'فشل تحديث باسوورد الواي فاي'),
                        ),
                      );
                    },
                    child: const Text('حفظ باسوورد الواي فاي'),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text('تغيير باسوورد صفحة الراوتر', style: Theme.of(context).textTheme.titleMedium),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _oldAdminPassCtrl,
                    obscureText: true,
                    decoration: const InputDecoration(labelText: 'كلمة المرور الحالية'),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: _newAdminPassCtrl,
                    obscureText: true,
                    decoration: const InputDecoration(labelText: 'كلمة المرور الجديدة'),
                  ),
                  const SizedBox(height: 12),
                  FilledButton(
                    onPressed: () async {
                      if (_newAdminPassCtrl.text.length < 6) return;
                      final ok = await ctrl.changeAdminPassword(
                        oldPassword: _oldAdminPassCtrl.text,
                        newPassword: _newAdminPassCtrl.text,
                      );
                      if (!context.mounted) return;
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(ok ? 'تم تحديث باسوورد الراوتر' : 'فشل تحديث باسوورد الراوتر'),
                        ),
                      );
                    },
                    child: const Text('حفظ باسوورد الراوتر'),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
