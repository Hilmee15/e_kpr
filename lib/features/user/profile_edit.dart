import 'package:flutter/material.dart';

import '../../core/format.dart';
import '../../core/store.dart';
import '../../core/theme.dart';
import '../../widgets/common.dart';

/// Ubah data pribadi: nama, email, nomor HP, dan alamat.
class ProfileEditScreen extends StatefulWidget {
  const ProfileEditScreen({super.key});

  @override
  State<ProfileEditScreen> createState() => _ProfileEditScreenState();
}

class _ProfileEditScreenState extends State<ProfileEditScreen> {
  late final _nama = TextEditingController(text: store.user?.nama ?? '');
  late final _email = TextEditingController(text: store.user?.email ?? '');
  late final _hp = TextEditingController(text: store.user?.hp ?? '');
  late final _alamat = TextEditingController(text: store.user?.alamat ?? '');
  String? _errNama;

  @override
  void dispose() {
    for (final c in [_nama, _email, _hp, _alamat]) {
      c.dispose();
    }
    super.dispose();
  }

  void _simpan() {
    final nama = _nama.text.trim();
    if (nama.length < 3) {
      setState(() => _errNama = 'Nama minimal 3 karakter.');
      return;
    }
    store.updateProfile(
      nama: nama,
      email: _email.text,
      hp: _hp.text,
      alamat: _alamat.text,
    );
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: const PageAppBar('Data Pribadi'),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        children: [
          LabeledField(
            label: 'Nama lengkap',
            controller: _nama,
            error: _errNama,
          ),
          const SizedBox(height: 14),
          LabeledField(
            label: 'Email',
            controller: _email,
            keyboard: TextInputType.emailAddress,
          ),
          const SizedBox(height: 14),
          LabeledField(
            label: 'Nomor HP',
            controller: _hp,
            keyboard: TextInputType.phone,
          ),
          const SizedBox(height: 14),
          LabeledField(
            label: 'Alamat',
            controller: _alamat,
            hint: 'Sesuai KTP',
          ),
          const SizedBox(height: 20),
          BigButton('Simpan perubahan', onTap: _simpan),
        ],
      ),
    );
  }
}

/// Ubah pekerjaan dan penghasilan, yang dipakai cek kelayakan.
class WorkEditScreen extends StatefulWidget {
  const WorkEditScreen({super.key});

  @override
  State<WorkEditScreen> createState() => _WorkEditScreenState();
}

class _WorkEditScreenState extends State<WorkEditScreen> {
  late final _pekerjaan = TextEditingController(
    text: store.user?.pekerjaan ?? '',
  );
  late final _penghasilan = TextEditingController(
    text: _angka(store.user?.penghasilan),
  );
  late final _pengeluaran = TextEditingController(
    text: _angka(store.user?.pengeluaran),
  );

  static String _angka(int? nilai) =>
      nilai == null || nilai == 0 ? '' : nilai.toString();

  @override
  void dispose() {
    for (final c in [_pekerjaan, _penghasilan, _pengeluaran]) {
      c.dispose();
    }
    super.dispose();
  }

  void _simpan() {
    store.updateProfile(
      pekerjaan: _pekerjaan.text,
      penghasilan: int.tryParse(hanyaAngka(_penghasilan.text)) ?? 0,
      pengeluaran: int.tryParse(hanyaAngka(_pengeluaran.text)) ?? 0,
    );
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: const PageAppBar('Pekerjaan & Penghasilan'),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        children: [
          const Text(
            'Data ini dipakai untuk cek kelayakan. Saat ini hanya tersimpan di perangkat.',
            style: TextStyle(fontSize: 12, color: Ek.ink2, height: 1.55),
          ),
          const SizedBox(height: 16),
          LabeledField(
            label: 'Pekerjaan',
            controller: _pekerjaan,
            hint: 'contoh: pegawai swasta',
          ),
          const SizedBox(height: 14),
          LabeledField(
            label: 'Penghasilan per bulan (Rp)',
            controller: _penghasilan,
            keyboard: TextInputType.number,
          ),
          const SizedBox(height: 14),
          LabeledField(
            label: 'Pengeluaran rutin per bulan (Rp)',
            controller: _pengeluaran,
            keyboard: TextInputType.number,
          ),
          const SizedBox(height: 20),
          BigButton('Simpan perubahan', onTap: _simpan),
        ],
      ),
    );
  }
}
