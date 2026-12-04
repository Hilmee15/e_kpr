import 'package:flutter/material.dart';

import '../../core/models.dart';
import '../../core/store.dart';
import '../../core/theme.dart';
import '../../widgets/common.dart';

/// Kelola komplain nasabah: lihat, lalu setujui, tangani, atau tolak.
class AdminDisputesPage extends StatefulWidget {
  const AdminDisputesPage({super.key});

  @override
  State<AdminDisputesPage> createState() => _AdminDisputesPageState();
}

class _AdminDisputesPageState extends State<AdminDisputesPage> {
  List<DisputeItem> _daftar = [];
  bool _memuat = true;

  @override
  void initState() {
    super.initState();
    _muat();
  }

  Future<void> _muat() async {
    try {
      final d = await store.api.adminDisputes();
      if (!mounted) return;
      setState(() {
        _daftar = d;
        _memuat = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _memuat = false);
    }
  }

  Future<void> _putuskan(DisputeItem d) async {
    final diubah = await showSheet<bool>(
      context,
      (_) => _PutuskanSheet(d),
    );
    if (diubah == true) _muat();
  }

  @override
  Widget build(BuildContext context) {
    if (_memuat) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(32),
          child: CircularProgressIndicator(),
        ),
      );
    }
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        if (_daftar.isEmpty)
          const CardX(
            child: EmptyNote(
              'Belum ada komplain masuk.',
              padding: EdgeInsets.symmetric(vertical: 20),
            ),
          )
        else
          CardX(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 2),
            child: Column(
              children: [
                for (final (i, d) in _daftar.indexed) ...[
                  _DisputeRow(d, onBuka: () => _putuskan(d)),
                  if (i != _daftar.length - 1) const Divider(),
                ],
              ],
            ),
          ),
      ],
    );
  }
}

class _DisputeRow extends StatelessWidget {
  const _DisputeRow(this.dispute, {required this.onBuka});

  final DisputeItem dispute;
  final VoidCallback onBuka;

  @override
  Widget build(BuildContext context) {
    final Widget stempel = switch (dispute.status) {
      'resolved' => const Stamp('Selesai', color: Ek.ok),
      'in_review' => const Stamp('Ditangani', color: Ek.warn),
      'rejected' => const Stamp('Ditolak', color: Ek.bad),
      _ => const Stamp('Baru'),
    };
    return InkWell(
      onTap: onBuka,
      borderRadius: BorderRadius.circular(8),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    dispute.subjek,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                stempel,
              ],
            ),
            const SizedBox(height: 4),
            Text(
              dispute.userNama.isEmpty ? 'Nasabah' : dispute.userNama,
              style: const TextStyle(fontSize: 11, color: Ek.ink2),
            ),
            const SizedBox(height: 4),
            Text(
              dispute.isi,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 11.5,
                color: Ek.ink2,
                height: 1.5,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PutuskanSheet extends StatefulWidget {
  const _PutuskanSheet(this.dispute);

  final DisputeItem dispute;

  @override
  State<_PutuskanSheet> createState() => _PutuskanSheetState();
}

class _PutuskanSheetState extends State<_PutuskanSheet> {
  String _status = 'in_review';
  final _catatan = TextEditingController();
  String? _error;
  bool _memproses = false;

  @override
  void dispose() {
    _catatan.dispose();
    super.dispose();
  }

  Future<void> _simpan() async {
    final catatan = _catatan.text.trim();
    if (( _status == 'resolved' || _status == 'rejected') && catatan.isEmpty) {
      setState(() => _error = 'Catatan admin wajib untuk memutuskan.');
      return;
    }
    setState(() {
      _error = null;
      _memproses = true;
    });
    try {
      await store.adminDecideDispute(
        widget.dispute.id,
        status: _status,
        adminNote: catatan,
      );
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = '$e';
        _memproses = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return SheetForm(
      title: 'Tangani komplain',
      children: [
        Text(
          widget.dispute.subjek,
          style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 6),
        Text(
          widget.dispute.isi,
          style: const TextStyle(
            fontSize: 12,
            color: Ek.ink2,
            height: 1.55,
          ),
        ),
        if (widget.dispute.caseRef.isNotEmpty) ...[
          const SizedBox(height: 6),
          Text(
            'Pengajuan: ${widget.dispute.caseRef}',
            style: const TextStyle(fontSize: 11, color: Ek.ink2),
          ),
        ],
        if (widget.dispute.adminNote.isNotEmpty) ...[
          const SizedBox(height: 10),
          Text(
            'Catatan sebelumnya: ${widget.dispute.adminNote}',
            style: const TextStyle(fontSize: 11, color: Ek.ink2),
          ),
        ],
        const SizedBox(height: 14),
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: [
            for (final e in const {
              'in_review': 'Ditangani',
              'resolved': 'Selesai',
              'rejected': 'Ditolak',
            }.entries)
              PillChip(
                label: e.value,
                selected: _status == e.key,
                onTap: () => setState(() => _status = e.key),
              ),
          ],
        ),
        const SizedBox(height: 12),
        LabeledField(
          label: 'Catatan admin',
          controller: _catatan,
          hint: 'Penjelasan untuk nasabah',
          error: _error,
        ),
        const SizedBox(height: 18),
        BigButton(
          _memproses ? 'Memproses...' : 'Simpan keputusan',
          onTap: _memproses ? null : _simpan,
        ),
      ],
    );
  }
}
