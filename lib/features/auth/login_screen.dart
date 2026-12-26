import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../controllers/router_controller.dart';
import '../../core/theme/app_theme.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _gatewayCtrl = TextEditingController(text: '192.168.1.1');
  final _userCtrl = TextEditingController(text: 'admin');
  final _passCtrl = TextEditingController();
  bool _obscure = true;
  bool _remember = true;

  @override
  void initState() {
    super.initState();
    _bootstrap();
  }

  Future<void> _bootstrap() async {
    final ctrl = context.read<RouterController>();
    final saved = await ctrl.loadSavedCredentials();
    if (!mounted) return;
    if (saved != null) {
      _gatewayCtrl.text = saved.gatewayIp;
      _userCtrl.text = saved.username;
      _passCtrl.text = saved.password;
      return;
    }
    final gw = await ctrl.detectGateway();
    if (mounted) _gatewayCtrl.text = gw;
  }

  @override
  void dispose() {
    _gatewayCtrl.dispose();
    _userCtrl.dispose();
    _passCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ctrl = context.watch<RouterController>();

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(24),
                    child: Image.asset(
                      'assets/logo.png',
                      width: 96,
                      height: 96,
                      fit: BoxFit.cover,
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  'وصْلة | Wasla',
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                ),
                const SizedBox(height: 6),
                Text(
                  'إدارة حقيقية مباشرة لراوترات الفايبر\nFiberHome • Huawei • ZTE • Nokia',
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: Colors.white70,
                      ),
                ),
                const SizedBox(height: 32),
                TextField(
                  controller: _gatewayCtrl,
                  decoration: const InputDecoration(
                    labelText: 'عنوان الراوتر (Gateway)',
                    prefixIcon: Icon(Icons.lan_rounded),
                  ),
                ),
                const SizedBox(height: 14),
                TextField(
                  controller: _userCtrl,
                  decoration: const InputDecoration(
                    labelText: 'اسم المستخدم للراوتر',
                    prefixIcon: Icon(Icons.person_outline_rounded),
                  ),
                ),
                const SizedBox(height: 14),
                TextField(
                  controller: _passCtrl,
                  obscureText: _obscure,
                  decoration: InputDecoration(
                    labelText: 'كلمة مرور صفحة الراوتر',
                    prefixIcon: const Icon(Icons.lock_outline_rounded),
                    suffixIcon: IconButton(
                      icon: Icon(_obscure ? Icons.visibility_off : Icons.visibility),
                      onPressed: () => setState(() => _obscure = !_obscure),
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                CheckboxListTile(
                  value: _remember,
                  onChanged: (v) => setState(() => _remember = v ?? true),
                  title: const Text('حفظ البيانات مشفرة على جهازي'),
                  contentPadding: EdgeInsets.zero,
                  controlAffinity: ListTileControlAffinity.leading,
                ),
                if (ctrl.errorMessage != null) ...[
                  const SizedBox(height: 8),
                  Text(
                    ctrl.errorMessage!,
                    style: const TextStyle(color: AppTheme.danger),
                    textAlign: TextAlign.center,
                  ),
                ],
                const SizedBox(height: 20),
                FilledButton.icon(
                  onPressed: ctrl.isLoading
                      ? null
                      : () => ctrl.connect(
                            gatewayIp: _gatewayCtrl.text,
                            username: _userCtrl.text,
                            password: _passCtrl.text,
                            remember: _remember,
                          ),
                  icon: ctrl.isLoading
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.wifi_protected_setup_rounded),
                  label: Text(ctrl.isLoading ? 'جاري الاتصال والكشف...' : 'اتصال بالراوتر'),
                  style: FilledButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    backgroundColor: AppTheme.primary,
                    foregroundColor: Colors.black,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
