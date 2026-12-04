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
  final _email = TextEditingController();
  final _token = TextEditingController();
  final _sandiBaru = TextEditingController();
  bool _emailDikirim = false;
  bool _memproses = false;
  String? _error;

  @override
  void dispose() {
    for (final c in [_email, _token, _sandiBaru]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _mintaToken() async {
    setState(() {
      _error = null;
      _memproses = true;
    });
    final hasil = await store.requestReset(_email.text);
    if (!mounted) return;
    setState(() {
      _memproses = false;
      _emailDikirim = true;
      // server mode dev mengembalikan token langsung; deployment sungguhan
      // mengirim lewat email sehingga kolom token diisi manual
      _token.text = hasil ?? '';
      if (hasil == null) _error = hasil;
    });
  }

  Future<void> _simpan() async {
    setState(() {
      _error = null;
      _memproses = true;
    });
    final error = await store.resetPassword(
      token: _token.text.trim(),
      baru: _sandiBaru.text,
    );
    if (!mounted) return;
    setState(() => _memproses = false);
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
            'Masukkan email terdaftar untuk minta token reset, lalu isi token '
            'beserta kata sandi barumu.',
            style: TextStyle(fontSize: 12.5, color: Ek.ink2, height: 1.55),
          ),
          const SizedBox(height: 16),
          LabeledField(
            label: 'Email terdaftar',
            controller: _email,
            hint: 'nama@email.com',
            keyboard: TextInputType.emailAddress,
          ),
          if (_emailDikirim) ...[
            const SizedBox(height: 14),
            LabeledField(
              label: 'Token reset',
              controller: _token,
              hint: 'Tempel token dari server',
            ),
            const SizedBox(height: 14),
            LabeledField(
              label: 'Kata sandi baru',
              controller: _sandiBaru,
              hint: 'Minimal 8 karakter',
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
            _memproses
                ? 'Memproses...'
                : (_emailDikirim ? 'Simpan sandi baru' : 'Lanjut'),
            onTap: _memproses ? null : (_emailDikirim ? _simpan : _mintaToken),
          ),
        ],
      ),
    );
  }
}
