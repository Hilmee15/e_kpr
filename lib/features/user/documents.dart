import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../../core/models.dart';
import '../../core/store.dart';
import '../../core/theme.dart';
import '../../widgets/common.dart';

/// Tab Dokumen: checklist per jenis KPR dengan status tiap dokumen.
class DocumentsTab extends StatefulWidget {
  const DocumentsTab({super.key});

  @override
  State<DocumentsTab> createState() => _DocumentsTabState();
}

class _DocumentsTabState extends State<DocumentsTab> {
  String _jenisDipilih = 'secondary';
  bool _mengunggah = false;

  /// Pilih foto lalu kirim ke slot dokumen [index] pada pengajuan aktif.
  Future<void> _unggahSlot(int index) async {
    if (store.activeCase == null || _mengunggah) return;
    final foto = await ImagePicker().pickImage(
      source: ImageSource.gallery,
      maxWidth: 1600,
      imageQuality: 85,
    );
    if (foto == null || !mounted) return;
    setState(() => _mengunggah = true);
    final error = await store.uploadDoc(index, foto.path);
    if (!mounted) return;
    setState(() => _mengunggah = false);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          error ??
              'Berkas terkirim, menunggu pemeriksaan admin.',
        ),
      ),
    );
  }

  /// Kirim ke slot "belum" pertama, dipakai tombol unggah utama.
  Future<void> _unggah() async {
    final docs = store.docsFor(jenisAktif);
    final sisa = docs.indexWhere((d) => d.status == DocStatus.belum);
    if (sisa < 0) return;
    await _unggahSlot(sisa);
  }

  /// Jenis KPR pengajuan yang berjalan. Tanpa pengajuan, pemakai bebas melihat
  /// checklist jenis lain.
  String get jenisAktif => store.activeCase?.jenis ?? _jenisDipilih;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) {
        final jenis = jenisAktif;
        final docs = store.docsFor(jenis);
        final (terkirim, total) = store.docProgress(jenis);
        final judul = store.activeCase == null
            ? 'Dokumen'
            : 'Dokumen: ${jenisKprLabel[jenis]}';
        return Scaffold(
          appBar: PageAppBar(judul),
          body: ListView(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
            children: [
              if (store.activeCase == null)
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    for (final e in jenisKprLabel.entries)
                      PillChip(
                        label: e.value,
                        selected: _jenisDipilih == e.key,
                        onTap: () => setState(() => _jenisDipilih = e.key),
                      ),
                  ],
                ),
              const SizedBox(height: 12),
              Row(
                children: [
                  const Expanded(
                    child: Text(
                      'Kelengkapan dokumen',
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    '$terkirim dari $total',
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                      color: Ek.pinkInk,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: LinearProgressIndicator(
                  value: total == 0 ? 0 : terkirim / total,
                  minHeight: 5,
                  color: Ek.pink,
                  backgroundColor: Ek.surface,
                ),
              ),
              const SizedBox(height: 14),
              CardX(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 2,
                ),
                child: Column(
                  children: [
                    for (final (i, d) in docs.indexed) ...[
                      _DocRow(
                        doc: d,
                        nomor: i + 1,
                        onFotoUlang: () => _unggahSlot(i),
                      ),
                      if (i != docs.length - 1) const Divider(),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 14),
              BigButton(
                _mengunggah ? 'Mengunggah...' : 'Foto & unggah dokumen',
                onTap: _mengunggah ? null : _unggah,
              ),
              const SizedBox(height: 8),
              const Text(
                'Hasil pemeriksaan admin dikirim ke notifikasi, biasanya 1x24 jam.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 10.5, color: Ek.ink2, height: 1.5),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _DocRow extends StatelessWidget {
  const _DocRow({
    required this.doc,
    required this.nomor,
    required this.onFotoUlang,
  });

  final DocItem doc;
  final int nomor;
  final VoidCallback onFotoUlang;

  @override
  Widget build(BuildContext context) {
    final Widget stempel = switch (doc.status) {
      DocStatus.lolos => const Stamp('Lolos', color: Ek.ok),
      DocStatus.menunggu => const Stamp('Menunggu'),
      DocStatus.ditolak => const Stamp('Ditolak', color: Ek.bad),
      DocStatus.belum => const Stamp('Belum'),
    };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            SizedBox(
              width: 26,
              child: Text(
                nomor.toString().padLeft(2, '0'),
                style: const TextStyle(
                  fontSize: 10.5,
                  fontWeight: FontWeight.w800,
                  color: Ek.ink2,
                ),
              ),
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 13),
                child: Text(
                  doc.nama,
                  style: const TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 8),
            stempel,
          ],
        ),
        if (doc.status == DocStatus.menunggu)
          Padding(
            padding: const EdgeInsets.only(left: 26, bottom: 12),
            child: Text(
              '${doc.berkas ?? 'Berkas'} diperiksa admin, biasanya selesai dalam 1x24 jam.',
              style: const TextStyle(
                fontSize: 11.5,
                color: Ek.ink2,
                height: 1.5,
              ),
            ),
          ),
        if (doc.status == DocStatus.ditolak)
          Padding(
            padding: const EdgeInsets.only(left: 26, bottom: 14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  doc.catatan ?? 'Dokumen ditolak admin.',
                  style: const TextStyle(
                    fontSize: 11.5,
                    color: Ek.bad,
                    height: 1.5,
                  ),
                ),
                const SizedBox(height: 10),
                ActionPill(
                  'Foto ulang',
                  icon: Icons.camera_alt_outlined,
                  onTap: onFotoUlang,
                ),
              ],
            ),
          ),
      ],
    );
  }
}
