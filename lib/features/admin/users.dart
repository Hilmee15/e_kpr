import 'package:flutter/material.dart';

import '../../core/models.dart';
import '../../core/store.dart';
import '../../core/theme.dart';
import '../../widgets/common.dart';

/// Kelola nasabah: ubah data dan hapus akun.
class AdminUsersPage extends StatelessWidget {
  const AdminUsersPage({super.key});

  Future<void> _hapus(BuildContext context, UserProfile u) async {
    final yakin = await confirm(
      context,
      title: 'Hapus nasabah?',
      message: '${u.nama} beserta pengajuannya akan dihapus.',
      confirmLabel: 'Hapus',
    );
    if (yakin) store.deleteUser(u.id);
  }

  @override
  Widget build(BuildContext context) {
    final nasabah = store.nasabah;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        if (nasabah.isEmpty)
          const CardX(
            child: EmptyNote(
              'Belum ada nasabah terdaftar.',
              padding: EdgeInsets.symmetric(vertical: 20),
            ),
          )
        else
          CardX(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 2),
            child: Column(
              children: [
                for (final (i, u) in nasabah.indexed) ...[
                  _NasabahRow(
                    u,
                    onUbah: () =>
                        showSheet<void>(context, (_) => _UbahSheet(u)),
                    onHapus: () => _hapus(context, u),
                  ),
                  if (i != nasabah.length - 1) const Divider(),
                ],
              ],
            ),
          ),
      ],
    );
  }
}

class _NasabahRow extends StatelessWidget {
  const _NasabahRow(this.user, {required this.onUbah, required this.onHapus});

  final UserProfile user;
  final VoidCallback onUbah;
  final VoidCallback onHapus;

  @override
  Widget build(BuildContext context) {
    final Widget status;
    if (user.verified) {
      status = const Stamp('Terverifikasi', color: Ek.ok);
    } else if (user.verifying) {
      status = const Stamp('Diperiksa', color: Ek.warn);
    } else {
      status = const Stamp('Belum verifikasi');
    }
    return Row(
      children: [
        Container(
          width: 38,
          height: 38,
          decoration: BoxDecoration(
            color: Ek.pinkSoft,
            borderRadius: BorderRadius.circular(11),
          ),
          child: Center(
            child: Text(
              user.inisial,
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w800,
                color: Ek.pinkInk,
              ),
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  user.nama,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                Text(
                  user.email,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 11, color: Ek.ink2),
                ),
                const SizedBox(height: 6),
                status,
              ],
            ),
          ),
        ),
        IconButton(
          tooltip: 'Ubah',
          onPressed: onUbah,
          icon: const Icon(Icons.edit_outlined, size: 18),
        ),
        IconButton(
          tooltip: 'Hapus',
          onPressed: onHapus,
          color: Ek.bad,
          icon: const Icon(Icons.delete_outline, size: 18),
        ),
      ],
    );
  }
}

class _UbahSheet extends StatefulWidget {
  const _UbahSheet(this.user);

  final UserProfile user;

  @override
  State<_UbahSheet> createState() => _UbahSheetState();
}

class _UbahSheetState extends State<_UbahSheet> {
  late final _nama = TextEditingController(text: widget.user.nama);
  late final _email = TextEditingController(text: widget.user.email);
  late final _hp = TextEditingController(text: widget.user.hp);
  String? _errNama;

  @override
  void dispose() {
    for (final c in [_nama, _email, _hp]) {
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
    store.updateUser(
      widget.user.id,
      nama: nama,
      email: _email.text,
      hp: _hp.text,
    );
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    return SheetForm(
      title: 'Ubah data nasabah',
      children: [
        LabeledField(label: 'Nama', controller: _nama, error: _errNama),
        const SizedBox(height: 12),
        LabeledField(
          label: 'Email',
          controller: _email,
          keyboard: TextInputType.emailAddress,
        ),
        const SizedBox(height: 12),
        LabeledField(
          label: 'Nomor HP',
          controller: _hp,
          keyboard: TextInputType.phone,
        ),
        const SizedBox(height: 18),
        BigButton('Simpan', onTap: _simpan),
      ],
    );
  }
}
