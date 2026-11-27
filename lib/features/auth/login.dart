import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/store.dart';
import '../../core/theme.dart';
import '../../widgets/common.dart';
import '../admin/shell.dart';
import '../user/shell.dart';
import 'forgot.dart';
import 'register.dart';

/// Layar masuk dengan dua cara: nomor HP + OTP, atau email + kata sandi.
class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  static const _panjangOtp = 6;

  bool _modeOtp = true;
  String? _error;
  final _hp = TextEditingController();
  final _email = TextEditingController();
  final _sandi = TextEditingController();
  final _otp = List.generate(_panjangOtp, (_) => TextEditingController());
  final _fokusOtp = List.generate(_panjangOtp, (_) => FocusNode());

  @override
  void dispose() {
    for (final c in [_hp, _email, _sandi, ..._otp]) {
      c.dispose();
    }
    for (final f in _fokusOtp) {
      f.dispose();
    }
    super.dispose();
  }

  void _masuk() {
    final error = _modeOtp
        ? store.loginHp(_hp.text, _otp.map((c) => c.text).join())
        : store.loginEmail(_email.text, _sandi.text);
    if (!mounted) return;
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
            _pilihMode(),
            const SizedBox(height: 18),
            if (_modeOtp) ...[
              LabeledField(
                label: 'Nomor HP',
                controller: _hp,
                hint: '08xx-xxxx-xxxx',
                keyboard: TextInputType.phone,
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  for (var i = 0; i < _panjangOtp; i++)
                    Expanded(
                      child: Padding(
                        padding: EdgeInsets.only(
                          right: i == _panjangOtp - 1 ? 0 : 6,
                        ),
                        child: TextField(
                          controller: _otp[i],
                          focusNode: _fokusOtp[i],
                          keyboardType: TextInputType.number,
                          inputFormatters: [
                            FilteringTextInputFormatter.digitsOnly,
                            LengthLimitingTextInputFormatter(1),
                          ],
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                          ),
                          decoration: const InputDecoration(
                            contentPadding: EdgeInsets.symmetric(vertical: 12),
                            counterText: '',
                          ),
                          onChanged: (isi) {
                            if (isi.isNotEmpty && i < _panjangOtp - 1) {
                              _fokusOtp[i + 1].requestFocus();
                            }
                          },
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 6),
              const Text(
                'Kode OTP demo: 123456. Pengiriman lewat WhatsApp belum tersedia.',
                style: TextStyle(fontSize: 11.5, color: Ek.ink2, height: 1.5),
              ),
              const SizedBox(height: 16),
            ] else ...[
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
            ],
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
            BigButton('Masuk', onTap: _masuk),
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

  Widget _pilihMode() {
    Widget segmen(String label, bool aktif, VoidCallback onTap) {
      return Expanded(
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(999),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 11),
            decoration: BoxDecoration(
              color: aktif ? Ek.surface : Colors.transparent,
              borderRadius: BorderRadius.circular(999),
            ),
            child: Text(
              label,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
                color: aktif ? Ek.ink : Ek.ink2,
              ),
            ),
          ),
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: Ek.bg,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        children: [
          segmen(
            'Nomor HP & OTP',
            _modeOtp,
            () => setState(() {
              _modeOtp = true;
              _error = null;
            }),
          ),
          segmen(
            'Email & sandi',
            !_modeOtp,
            () => setState(() {
              _modeOtp = false;
              _error = null;
            }),
          ),
        ],
      ),
    );
  }
}
