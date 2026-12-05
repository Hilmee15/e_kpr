import 'dart:async';

import 'package:flutter/material.dart';

import '../../core/store.dart';
import '../../core/theme.dart';
import '../admin/shell.dart';
import '../user/shell.dart';
import 'login.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  Timer? _timer;
  bool _siap = false;

  @override
  void initState() {
    super.initState();
    _siapkan();
    _timer = Timer(const Duration(milliseconds: 1600), _lanjut);
  }

  /// Pulihkan sesi dan tarik data server; timer minimal 1,6 detik tetap
  /// berjalan supaya layar pembuka tidak berkedip. Kegagalan apa pun tetap
  /// melanjutkan ke layar berikutnya.
  Future<void> _siapkan() async {
    try {
      await store.boot();
    } catch (_) {
      // jangan pernah macet di splash
    }
    _siap = true;
    if (mounted) _lanjut();
  }

  void _lanjut() {
    if (!mounted || !_siap) return;
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(
        builder: (_) => store.isAdmin
            ? const AdminShell()
            : (store.user != null ? const UserShell() : const LoginScreen()),
      ),
      (route) => false,
    );
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Ek.surface,
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: const [
            Text(
              'E-KPR',
              style: TextStyle(
                fontSize: 34,
                fontWeight: FontWeight.w800,
                letterSpacing: -1,
              ),
            ),
            SizedBox(height: 6),
            Text(
              'Urus KPR sampai balik nama',
              style: TextStyle(fontSize: 12.5, color: Ek.ink2),
            ),
            SizedBox(height: 28),
            SizedBox(
              width: 120,
              child: LinearProgressIndicator(
                minHeight: 3,
                color: Ek.pink,
                backgroundColor: Ek.pinkSoft,
                borderRadius: BorderRadius.all(Radius.circular(2)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
