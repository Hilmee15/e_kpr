import 'package:flutter/material.dart';

import '../../core/store.dart';
import '../../core/theme.dart';
import '../../widgets/common.dart';
import '../admin/shell.dart';
import '../user/shell.dart';
import 'forgot.dart';
import 'register.dart';

/// Layar masuk dengan email dan kata sandi.
class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  String? _error;
  bool _memproses = false;
  final _email = TextEditingController();
  final _sandi = TextEditingController();

  @override
  void dispose() {
    _email.dispose();
    _sandi.dispose();
    super.dispose();
  }

  Future<void> _masuk() async {
    setState(() {
      _error = null;
      _memproses = true;
    });
    final error = await store.loginEmail(_email.text, _sandi.text);
    if (!mounted) return;
    setState(() => _memproses = false);
    if (error != null) {
      setState(() => _error = error);
      return;
    }
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(
        builder: (_) => store.isAdmin ? const AdminShell() : const UserShell(),
      ),
      (route) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Ek.surface,
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 28, 20, 24),
          children: [
            const Text(
              'E-KPR',
              style: TextStyle(
                fontSize: 28,
                fontWeight: FontWeight.w800,
                letterSpacing: -0.5,
              ),
            ),
            const SizedBox(height: 4),
            const Text(
              'Masuk untuk memantau pengajuan KPR-mu.',
              style: TextStyle(fontSize: 13, color: Ek.ink2, height: 1.5),
            ),
            const SizedBox(height: 22),
            LabeledField(
              label: 'Email',
              controller: _email,
              hint: 'nama@email.com',
              keyboard: TextInputType.emailAddress,
            ),
            const SizedBox(height: 14),
            LabeledField(
              label: 'Kata sandi',
              controller: _sandi,
              obscure: true,
            ),
            const SizedBox(height: 16),
            if (_error != null) ...[
              Text(
                _error!,
                style: const TextStyle(
                  fontSize: 12.5,
                  color: Ek.bad,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 12),
            ],
            BigButton(
              _memproses ? 'Memproses...' : 'Masuk',
              onTap: _memproses ? null : _masuk,
            ),
            const SizedBox(height: 8),
            Wrap(
              alignment: WrapAlignment.center,
              children: [
                TextButton(
                  onPressed: () => push(context, const RegisterScreen()),
                  child: const Text('Daftar akun baru'),
                ),
                TextButton(
                  onPressed: () => push(context, const ForgotScreen()),
                  style: TextButton.styleFrom(foregroundColor: Ek.ink2),
                  child: const Text('Lupa sandi?'),
                ),
              ],
            ),
            const SizedBox(height: 12),
            const Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.privacy_tip_outlined, size: 14, color: Ek.ink2),
                SizedBox(width: 6),
                Flexible(
                  child: Text(
                    'Data pribadimu dilindungi UU No. 27/2022 tentang PDP.',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 11, color: Ek.ink2, height: 1.5),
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
