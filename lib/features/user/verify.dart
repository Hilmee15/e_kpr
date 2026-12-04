import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../../core/store.dart';
import '../../core/theme.dart';
import '../../widgets/common.dart';
import '../user/shell.dart';

/// Verifikasi identitas dengan foto e-KTP dan selfie, diunggah ke server
/// untuk diperiksa admin.
class VerifyScreen extends StatefulWidget {
  const VerifyScreen({super.key, this.firstRun = false});

  /// True bila layar ini muncul tepat setelah pendaftaran, sehingga tombol
  /// lewat dan tombol kirim mengarah ke aplikasi nasabah.
  final bool firstRun;

  @override
  State<VerifyScreen> createState() => _VerifyScreenState();
}

class _VerifyScreenState extends State<VerifyScreen> {
  String? _ktp;
  String? _selfie;
  bool _memilihKtp = false;
  bool _memilihSelfie = false;
  bool _mengirim = false;

  Future<void> _pilih({required bool ktp}) async {
    final picker = ImagePicker();
    setState(() {
      if (ktp) {
        _memilihKtp = true;
      } else {
        _memilihSelfie = true;
      }
    });
    try {
      final foto = await picker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 1600,
        imageQuality: 85,
      );
      if (!mounted) return;
      setState(() {
        if (ktp) {
          _ktp = foto?.path;
          _memilihKtp = false;
        } else {
          _selfie = foto?.path;
          _memilihSelfie = false;
        }
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        if (ktp) {
          _memilihKtp = false;
        } else {
          _memilihSelfie = false;
        }
      });
    }
  }

  void _keAplikasi() {
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const UserShell()),
      (route) => false,
    );
  }

  Future<void> _kirim() async {
    if (_ktp == null || _selfie == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Pilih foto e-KTP dan selfie dulu.')),
      );
      return;
    }
    setState(() => _mengirim = true);
    final error = await store.submitVerification(
      ktpPath: _ktp!,
      selfiePath: _selfie!,
    );
    if (!mounted) return;
    setState(() => _mengirim = false);
    if (error != null) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(error)));
      return;
    }
    if (widget.firstRun) {
      _keAplikasi();
    } else {
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: PageAppBar(
        'Verifikasi Identitas',
        actions: [
          if (widget.firstRun)
            TextButton(
              onPressed: _keAplikasi,
              style: TextButton.styleFrom(foregroundColor: Ek.ink2),
              child: const Text('Lewati dulu'),
            ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        children: [
          const Text(
            'Akun terverifikasi membuat notaris dan bank percaya data pengajuanmu. '
            'Unggah satu foto e-KTP dan satu selfie.',
            style: TextStyle(fontSize: 12.5, color: Ek.ink2, height: 1.6),
          ),
          const SizedBox(height: 18),
          _KotakBerkas(
            ikon: Icons.badge_outlined,
            judul: 'Foto e-KTP',
            keterangan: 'Nomor dan foto terlihat jelas, tanpa pantulan cahaya',
            terpilih: _ktp != null,
            memilih: _memilihKtp,
            onTap: () => _pilih(ktp: true),
          ),
          const SizedBox(height: 12),
          _KotakBerkas(
            ikon: Icons.camera_alt_outlined,
            judul: 'Selfie dengan wajah terang',
            keterangan:
                'Tanpa topi atau kacamata gelap, wajah menghadap kamera',
            terpilih: _selfie != null,
            memilih: _memilihSelfie,
            onTap: () => _pilih(ktp: false),
          ),
          const SizedBox(height: 20),
          BigButton(
            _mengirim ? 'Mengunggah...' : 'Kirim untuk verifikasi',
            onTap: _mengirim ? null : _kirim,
          ),
          const SizedBox(height: 8),
          const Text(
            'Hasil pemeriksaan admin dikirim ke notifikasi, biasanya 1x24 jam.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 10.5, color: Ek.ink2),
          ),
        ],
      ),
    );
  }
}

class _KotakBerkas extends StatelessWidget {
  const _KotakBerkas({
    required this.ikon,
    required this.judul,
    required this.keterangan,
    required this.terpilih,
    required this.memilih,
    required this.onTap,
  });

  final IconData ikon;
  final String judul;
  final String keterangan;
  final bool terpilih;
  final bool memilih;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final warna = terpilih ? Ek.ok : Ek.ink2;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(Ek.radius),
      child: Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: Ek.surface,
          borderRadius: BorderRadius.circular(Ek.radius),
          border: Border.all(
            color: terpilih ? Ek.ok : Ek.line,
            width: terpilih ? 1.5 : 1.2,
          ),
        ),
        child: Row(
          children: [
            if (memilih)
              const SizedBox(
                width: 24,
                height: 24,
                child: CircularProgressIndicator(
                  strokeWidth: 2.4,
                  color: Ek.pink,
                ),
              )
            else
              Icon(ikon, size: 24, color: warna),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    terpilih ? 'Terpilih. Ketuk lagi untuk mengganti.' : judul,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w800,
                      color: terpilih ? Ek.ok : Ek.ink,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    terpilih ? judul : keterangan,
                    style: TextStyle(
                      fontSize: 11,
                      color: terpilih ? Ek.ok : Ek.ink2,
                      height: 1.45,
                    ),
                  ),
                ],
              ),
            ),
            if (terpilih) ...[
              const SizedBox(width: 8),
              const Icon(Icons.check_circle, size: 20, color: Ek.ok),
            ],
          ],
        ),
      ),
    );
  }
}
