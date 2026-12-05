import 'package:flutter/material.dart';

import '../../core/format.dart';
import '../../core/store.dart';
import '../../core/theme.dart';
import '../../widgets/common.dart';
import '../user/verify.dart';
import 'login.dart';

/// Pendaftaran selalu membuat akun nasabah. Akun admin sudah tersedia
/// bawaan dan tidak dibuat dari sini.
class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _nama = TextEditingController();
  final _email = TextEditingController();
  final _hp = TextEditingController();
  final _sandi = TextEditingController();
  String? _errNama;
  String? _errEmail;
  String? _errHp;
  String? _errSandi;
  bool _memproses = false;

  @override
  void dispose() {
    for (final c in [_nama, _email, _hp, _sandi]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _daftar() async {
    final errNama = _nama.text.trim().length < 3
        ? 'Nama minimal 3 karakter.'
        : null;
    final errEmail =
        RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]{2,}$').hasMatch(_email.text.trim())
        ? null
        : 'Format email belum benar.';
    final errHp = RegExp(r'^08\d{8,11}$').hasMatch(hanyaAngka(_hp.text))
        ? null
        : 'Gunakan format 08xx, 10 sampai 13 digit.';
    final errSandi = _sandi.text.length < 6 ? 'Minimal 6 karakter.' : null;

    if (errNama != null ||
        errEmail != null ||
        errHp != null ||
        errSandi != null) {
      setState(() {
        _errNama = errNama;
        _errEmail = errEmail;
        _errHp = errHp;
        _errSandi = errSandi;
      });
      return;
    }
    setState(() {
      _errNama = _errEmail = _errHp = _errSandi = null;
      _memproses = true;
    });
    final serverError = await store.register(
      nama: _nama.text,
      email: _email.text,
      hp: _hp.text,
      password: _sandi.text,
    );
    if (!mounted) return;
    setState(() => _memproses = false);
    if (serverError != null) {
      setState(() {
        // pesan duplikat ditaruh di kolom terkait, sisanya di kolom email
        _errEmail = serverError.toLowerCase().contains('email')
            ? serverError
            : null;
        _errHp = serverError.toLowerCase().contains('nomor')
            ? serverError
            : null;
        if (_errEmail == null && _errHp == null) _errEmail = serverError;
      });
      return;
    }
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const VerifyScreen(firstRun: true)),
      (route) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: const PageAppBar('Buat Akun'),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
        children: [
          LabeledField(
            label: 'Nama lengkap',
            controller: _nama,
            hint: 'Sesuai KTP',
            error: _errNama,
          ),
          const SizedBox(height: 14),
          LabeledField(
            label: 'Email',
            controller: _email,
            hint: 'nama@email.com',
            keyboard: TextInputType.emailAddress,
            error: _errEmail,
          ),
          const SizedBox(height: 14),
          LabeledField(
            label: 'Nomor HP',
            controller: _hp,
            hint: '08xx-xxxx-xxxx',
            keyboard: TextInputType.phone,
            error: _errHp,
          ),
          const SizedBox(height: 14),
          LabeledField(
            label: 'Kata sandi',
            controller: _sandi,
            hint: 'Minimal 6 karakter',
            obscure: true,
            error: _errSandi,
          ),
          const SizedBox(height: 20),
          BigButton(
            _memproses ? 'Memproses...' : 'Daftar',
            onTap: _memproses ? null : _daftar,
          ),
          const SizedBox(height: 12),
          const Text(
            'Data yang kamu isi dipakai untuk pengajuan KPR di aplikasi ini.',
            style: TextStyle(fontSize: 11.5, color: Ek.ink2, height: 1.55),
          ),
          const SizedBox(height: 4),
          Center(
            child: TextButton(
              onPressed: () => Navigator.of(context).pushReplacement(
                MaterialPageRoute(builder: (_) => const LoginScreen()),
              ),
              child: const Text('Sudah punya akun? Masuk'),
            ),
          ),
        ],
      ),
    );
  }
}
