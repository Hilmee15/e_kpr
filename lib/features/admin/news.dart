import 'package:flutter/material.dart';

import '../../core/models.dart';
import '../../core/store.dart';
import '../../core/theme.dart';
import '../../widgets/common.dart';

/// Kelola Kabar KPR. Berita yang disimpan di sini langsung tampil di sisi
/// nasabah.
class AdminNewsPage extends StatelessWidget {
  const AdminNewsPage({super.key});

  Future<void> _hapus(BuildContext context, NewsItem berita) async {
    final yakin = await confirm(
      context,
      title: 'Hapus berita?',
      message: '"${berita.judul}" akan dihapus.',
      confirmLabel: 'Hapus',
    );
    if (yakin) store.deleteNews(berita.id);
  }

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
      children: [
        SectionTitle(
          'Daftar berita',
          action: 'Tulis berita',
          onAction: () =>
              showSheet<void>(context, (_) => const _BeritaSheet(null)),
        ),
        const SampleDataNote(
          'Berita bawaan masih data contoh. Tulis, ubah, atau hapus sesuai kebutuhan.',
        ),
        const SizedBox(height: 8),
        if (store.news.isEmpty)
          const CardX(
            child: EmptyNote(
              'Belum ada berita.',
              padding: EdgeInsets.symmetric(vertical: 20),
            ),
          )
        else
          for (final n in store.news)
            _BeritaCard(
              n,
              onUbah: () => showSheet<void>(context, (_) => _BeritaSheet(n)),
              onHapus: () => _hapus(context, n),
            ),
      ],
    );
  }
}

class _BeritaCard extends StatelessWidget {
  const _BeritaCard(this.berita, {required this.onUbah, required this.onHapus});

  final NewsItem berita;
  final VoidCallback onUbah;
  final VoidCallback onHapus;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Ek.surface,
        borderRadius: BorderRadius.circular(Ek.radius),
        border: Border.all(color: Ek.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            berita.tanggal.toUpperCase(),
            style: const TextStyle(
              fontSize: 9.5,
              fontWeight: FontWeight.w800,
              letterSpacing: 0.6,
              color: Ek.ink2,
            ),
          ),
          const SizedBox(height: 5),
          Text(
            berita.judul,
            style: const TextStyle(
              fontSize: 13.5,
              fontWeight: FontWeight.w800,
              height: 1.35,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            berita.ringkas,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 11.5, color: Ek.ink2, height: 1.5),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              ActionPill(
                'Ubah',
                icon: Icons.edit_outlined,
                outlined: true,
                onTap: onUbah,
              ),
              ActionPill(
                'Hapus',
                icon: Icons.delete_outline,
                danger: true,
                onTap: onHapus,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _BeritaSheet extends StatefulWidget {
  const _BeritaSheet(this.berita);

  /// Null berarti berita baru.
  final NewsItem? berita;

  @override
  State<_BeritaSheet> createState() => _BeritaSheetState();
}

class _BeritaSheetState extends State<_BeritaSheet> {
  late final _judul = TextEditingController(text: widget.berita?.judul ?? '');
  late final _ringkas = TextEditingController(
    text: widget.berita?.ringkas ?? '',
  );
  late final _isi = TextEditingController(
    text: widget.berita?.isi.join('\n\n') ?? '',
  );
  String? _errJudul;
  String? _errIsi;

  @override
  void dispose() {
    for (final c in [_judul, _ringkas, _isi]) {
      c.dispose();
    }
    super.dispose();
  }

  void _simpan() {
    final paragraf = _isi.text
        .split(RegExp(r'\n\s*\n'))
        .map((p) => p.trim())
        .where((p) => p.isNotEmpty)
        .toList();
    setState(() {
      _errJudul = _judul.text.trim().isEmpty ? 'Judul wajib diisi.' : null;
      _errIsi = paragraf.isEmpty ? 'Isi berita wajib diisi.' : null;
    });
    if (_errJudul != null || _errIsi != null) return;
    store.saveNews(
      id: widget.berita?.id,
      judul: _judul.text,
      ringkas: _ringkas.text,
      isi: paragraf,
    );
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text('Berita disimpan.')));
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    return SheetForm(
      title: widget.berita == null ? 'Tulis berita' : 'Ubah berita',
      children: [
        LabeledField(label: 'Judul', controller: _judul, error: _errJudul),
        const SizedBox(height: 12),
        LabeledField(label: 'Ringkasan', controller: _ringkas),
        const SizedBox(height: 12),
        LabeledField(
          label: 'Isi berita',
          controller: _isi,
          hint: 'Pisahkan paragraf dengan baris kosong',
          maxLines: 6,
          error: _errIsi,
        ),
        const SizedBox(height: 18),
        BigButton('Simpan berita', onTap: _simpan),
      ],
    );
  }
}
