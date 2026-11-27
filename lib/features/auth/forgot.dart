import 'package:flutter/material.dart';

import '../../core/store.dart';
import '../../core/theme.dart';
import '../../widgets/common.dart';
import 'login.dart';

class ForgotScreen extends StatefulWidget {
  const ForgotScreen({super.key});

  @override
  State<ForgotScreen> createState() => _ForgotScreenState();
}

class _ForgotScreenState extends State<ForgotScreen> {
  final _hp = TextEditingController();
  final _otp = TextEditingController();
  final _sandiBaru = TextEditingController();
  bool _hpDitemukan = false;
  String? _error;

  @override
  void dispose() {
    for (final c in [_hp, _otp, _sandiBaru]) {
      c.dispose();
    }
    super.dispose();
  }

  void _periksaHp() {
    setState(() {
      _error = null;
      if (store.isHpRegistered(_hp.text)) {
        _hpDitemukan = true;
      } else {
        _error = 'Nomor HP tidak ditemukan.';
      }
    });
  }

  void _simpan() {
    final error = store.resetPassword(
      hp: _hp.text,
      code: _otp.text.trim(),
      baru: _sandiBaru.text,
    );
    if (!mounted) return;
    if (error != null) {
      setState(() => _error = error);
      return;
    }
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Kata sandi diperbarui. Silakan masuk.')),
    );
    Navigator.of(
      context,
    ).pushReplacement(MaterialPageRoute(builder: (_) => const LoginScreen()));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: const PageAppBar('Lupa Kata Sandi'),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
        children: [
          const Text(
            'Masukkan nomor HP terdaftar, lalu kode OTP demo 123456 dan kata sandi barumu.',
            style: TextStyle(fontSize: 12.5, color: Ek.ink2, height: 1.55),
          ),
          const SizedBox(height: 16),
          LabeledField(
            label: 'Nomor HP terdaftar',
            controller: _hp,
            hint: '08xx-xxxx-xxxx',
            keyboard: TextInputType.phone,
          ),
          if (_hpDitemukan) ...[
            const SizedBox(height: 14),
            LabeledField(
              label: 'Kode OTP',
              controller: _otp,
              hint: '123456',
              keyboard: TextInputType.number,
            ),
            const SizedBox(height: 14),
            LabeledField(
              label: 'Kata sandi baru',
              controller: _sandiBaru,
              hint: 'Minimal 6 karakter',
              obscure: true,
            ),
          ],
          if (_error != null) ...[
            const SizedBox(height: 12),
            Text(
              _error!,
              style: const TextStyle(
                fontSize: 12.5,
                color: Ek.bad,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
          const SizedBox(height: 18),
          BigButton(
            _hpDitemukan ? 'Simpan sandi baru' : 'Lanjut',
            onTap: _hpDitemukan ? _simpan : _periksaHp,
          ),
        ],
      ),
    );
  }
}
