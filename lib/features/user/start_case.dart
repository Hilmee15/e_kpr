import 'package:flutter/material.dart';

import '../../core/models.dart';
import '../../core/store.dart';
import '../../core/theme.dart';
import '../../widgets/common.dart';

/// Formulir memulai pengajuan: pilih jenis KPR dan isi alamat rumah.
Future<void> showStartCaseSheet(BuildContext context) {
  return showSheet<void>(context, (_) => const _StartCaseSheet());
}

class _StartCaseSheet extends StatefulWidget {
  const _StartCaseSheet();

  @override
  State<_StartCaseSheet> createState() => _StartCaseSheetState();
}

class _StartCaseSheetState extends State<_StartCaseSheet> {
  String _jenis = 'secondary';
  final _alamat = TextEditingController();
  String? _error;
  bool _memproses = false;

  @override
  void dispose() {
    _alamat.dispose();
    super.dispose();
  }

  Future<void> _mulai() async {
    final alamat = _alamat.text.trim();
    if (alamat.length < 5) {
      setState(
        () => _error = 'Isi alamat rumah, misal Citra Garden 2, Bekasi.',
      );
      return;
    }
    setState(() {
      _error = null;
      _memproses = true;
    });
    final error = await store.startCase(jenis: _jenis, rumah: alamat);
    if (!mounted) return;
    if (error != null) {
      setState(() {
        _error = error;
        _memproses = false;
      });
      return;
    }
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text(
          'Pengajuan dibuat. Pantau perkembangannya di tab Status.',
        ),
      ),
    );
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    return SheetForm(
      title: 'Mulai Pengajuan',
      children: [
        const Text(
          'Pilih jenis KPR dan isi alamat rumah yang mau dibeli.',
          style: TextStyle(fontSize: 12.5, color: Ek.ink2, height: 1.5),
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: [
            for (final e in jenisKprLabel.entries)
              PillChip(
                label: e.value,
                selected: _jenis == e.key,
                onTap: () => setState(() => _jenis = e.key),
              ),
          ],
        ),
        const SizedBox(height: 12),
        LabeledField(
          label: 'Alamat rumah',
          controller: _alamat,
          hint: 'Citra Garden 2, Bekasi',
          error: _error,
        ),
        const SizedBox(height: 18),
        BigButton(
          _memproses ? 'Memproses...' : 'Mulai Pengajuan',
          onTap: _memproses ? null : _mulai,
        ),
      ],
    );
  }
}
